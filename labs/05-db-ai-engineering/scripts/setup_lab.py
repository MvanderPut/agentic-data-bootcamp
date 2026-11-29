"""Prepare a freshly deployed lab in one step. Safe to re-run: finished work is detected and skipped.

    python scripts/setup_lab.py --participants-from-azure                 # bootcamp console deployment
    python scripts/setup_lab.py --participants-from-azure --only sql,pg-users   # after participants were added
    python scripts/setup_lab.py --participant-group "<group>"             # an Entra group of lab accounts instead

Steps
  sql       seed 300,000 orders, enable Database Hub performance monitoring, grant participant access
  pg        seed 2,000,000 payments, create the read-only role (and map the participant group, if used)
  pg-users  give every participant a PostgreSQL login of their own, so they can sign in with their own
            account name in any tool
  cosmos    load 100,000 orders into both containers

Participants come either from Azure (--participants-from-azure: every user that the bootcamp's console
deployment gave the Lab 05 Reader assignment on RESOURCE_GROUP) or from an Entra group
(--participant-group). Run as an organizer after scripts/use-console-environment.ps1. Reads .env.lab.
"""
from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "workload"))
sys.path.insert(0, str(ROOT / "scripts"))
from labenv import cosmos_container, load_env, pg_connect, sql_connect  # noqa: E402
from run_sql import run_pg, run_tsql, split_pg, split_tsql, substitute  # noqa: E402

STEPS = ("sql", "pg", "pg-users", "cosmos")
# Set by labautomation/global-event-deploy.ps1 on each participant's Reader assignment ($LabLab05ReaderDescription).
LAB05_READER_DESCRIPTION = "Agentic Data Bootcamp participant: read-only view of the shared Lab 05 databases"


def read(path: str, **variables: str) -> str:
    return substitute((ROOT / path).read_text(encoding="utf-8-sig"), variables)


def az(*args: str):
    result = subprocess.run(["az", *args, "-o", "json"], capture_output=True, text=True,
                            shell=(sys.platform == "win32"))
    if result.returncode != 0:
        raise RuntimeError(f"az {' '.join(args)} failed: {result.stderr.strip()}")
    return json.loads(result.stdout or "null")


def resolve_group(env: dict, name_or_id: str | None) -> tuple[str, str]:
    if not name_or_id and env.get("PARTICIPANT_GROUP_NAME") and env.get("PARTICIPANT_GROUP_ID"):
        return env["PARTICIPANT_GROUP_NAME"], env["PARTICIPANT_GROUP_ID"]
    key = name_or_id or env.get("PARTICIPANT_GROUP_ID")
    if not key:
        raise SystemExit("No participant group. Pass --participants-from-azure for a bootcamp console "
                         "deployment, or --participant-group.")
    group = az("ad", "group", "show", "--group", key)
    return group["displayName"], group["id"]


def participants_from_azure(env: dict) -> list[str]:
    """User principal names of the participants the console deployment gave read access to the lab."""
    subscription = env.get("SUBSCRIPTION_ID") or az("account", "show")["id"]
    scope = f"/subscriptions/{subscription}/resourceGroups/{env['RESOURCE_GROUP']}"
    assignments = az("role", "assignment", "list", "--scope", scope, "--role", "Reader")
    ids = sorted({a["principalId"] for a in assignments or []
                  if a.get("description") == LAB05_READER_DESCRIPTION and a.get("principalType") == "User"})
    if not ids:
        raise SystemExit(f"No participant Reader assignments on {scope}. Rerun the console deployment, or pass "
                         "--participant-group instead.")
    upns = [az("ad", "user", "show", "--id", object_id)["userPrincipalName"] for object_id in ids]
    print(f"Participants from Azure: {len(upns)}")
    return upns


def group_members(group_id: str) -> list[str]:
    members = az("ad", "group", "member", "list", "--group", group_id)
    return sorted(m["userPrincipalName"] for m in members if m.get("userPrincipalName"))


def setup_sql(env: dict, principals: list[str]) -> None:
    cur = sql_connect(env).cursor()
    if cur.execute("SELECT SCHEMA_ID(N'bootcamp')").fetchone()[0] is None:
        print("SQL: seeding 300,000 orders")
        run_tsql(env, split_tsql(read("sql/facilitator/00-setup.sql")), False)
    else:
        print("SQL: already seeded")
    print("SQL: enabling Database Hub performance monitoring")
    run_tsql(env, split_tsql(read("sql/facilitator/01-enable-database-hub.sql")), False)
    print("SQL: creating the read-only participant role")
    run_tsql(env, split_tsql(read("sql/facilitator/02-grant-participants.sql")), False)
    for principal in principals:
        print(f"SQL: granting read-only access to '{principal}'")
        run_tsql(env, split_tsql(read("sql/facilitator/03-add-participant.sql", Participant=principal)), False)


def setup_pg(env: dict, group: tuple[str, str] | None) -> None:
    from psycopg import sql

    if pg_connect(env).execute("SELECT to_regclass('payments.payment')").fetchone()[0] is None:
        print("PostgreSQL: seeding 2,000,000 payments (a few minutes)")
        run_pg(env, split_pg(read("postgresql/facilitator/00-setup.sql")), False, None)
    else:
        print("PostgreSQL: already seeded")
    admin = pg_connect(env, dbname="postgres")
    if group and admin.execute("SELECT 1 FROM pg_roles WHERE rolname = %s", (group[0],)).fetchone() is None:
        print(f"PostgreSQL: mapping Entra group '{group[0]}' to a role")
        run_pg(env, split_pg(read("postgresql/facilitator/01-create-entra-principal.sql",
                                  ParticipantGroup=group[0], ParticipantGroupObjectId=group[1])),
               False, "postgres")
    print("PostgreSQL: granting read-only access")
    run_pg(env, split_pg(read("postgresql/facilitator/02-grant-participants.sql")), False, None)
    if group:
        admin.execute(sql.SQL("GRANT lab_participant TO {}").format(sql.Identifier(group[0])))


def setup_pg_users(env: dict, upns: list[str]) -> None:
    from psycopg import sql

    if not upns:
        print("PostgreSQL: no participants yet; re-run with --only pg-users later")
        return
    admin = pg_connect(env, dbname="postgres")
    created = 0
    for upn in upns:
        if admin.execute("SELECT 1 FROM pg_roles WHERE rolname = %s", (upn,)).fetchone() is None:
            admin.execute("SELECT * FROM pgaadauth_create_principal(%s, false, false)", (upn,))
            created += 1
        admin.execute(sql.SQL("GRANT lab_participant TO {}").format(sql.Identifier(upn)))
    print(f"PostgreSQL: {len(upns)} participant logins ready ({created} new)")


def setup_cosmos(env: dict, orders: int) -> None:
    counts = {}
    for name in ("orders", "orders_tuned"):
        container = cosmos_container(env, name)
        counts[name] = sum(container.query_items("SELECT VALUE COUNT(1) FROM c", enable_cross_partition_query=True))
    if min(counts.values()) >= orders:
        print(f"Cosmos DB: already seeded {counts}")
        return
    print(f"Cosmos DB: loading {orders:,} orders into both containers (temporarily raises throughput)")
    subprocess.run([sys.executable, str(ROOT / "cosmosdb" / "facilitator" / "seed.py"), "--orders", str(orders)],
                   check=True)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--only", default=",".join(STEPS), help="Comma-separated steps: " + ", ".join(STEPS))
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--participants-from-azure", action="store_true",
                        help="Grant every participant the bootcamp console deployment gave access to RESOURCE_GROUP")
    source.add_argument("--participant-group", help="Group display name or object ID (default: PARTICIPANT_GROUP_ID in .env.lab)")
    parser.add_argument("--cosmos-orders", type=int, default=100_000)
    args = parser.parse_args()

    steps = [s.strip() for s in args.only.split(",") if s.strip()]
    unknown = set(steps) - set(STEPS)
    if unknown:
        raise SystemExit(f"Unknown step(s): {', '.join(sorted(unknown))}")

    env = load_env()
    group: tuple[str, str] | None = None
    users: list[str] = []
    if {"sql", "pg", "pg-users"} & set(steps):
        if args.participants_from_azure:
            users = participants_from_azure(env)
        else:
            group = resolve_group(env, args.participant_group)
            if "pg-users" in steps:
                users = group_members(group[1])

    for step in STEPS:
        if step not in steps:
            continue
        try:
            if step == "sql":
                setup_sql(env, [group[0]] if group else users)
            elif step == "pg":
                setup_pg(env, group)
            elif step == "pg-users":
                setup_pg_users(env, users)
            elif step == "cosmos":
                setup_cosmos(env, args.cosmos_orders)
        except RuntimeError as exc:
            raise SystemExit(f"\nStep '{step}' failed: {exc}\nFix the cause and re-run: python scripts/setup_lab.py --only {step}")
    print("\nSetup complete. Next: python scripts/smoke_test.py")


if __name__ == "__main__":
    main()
