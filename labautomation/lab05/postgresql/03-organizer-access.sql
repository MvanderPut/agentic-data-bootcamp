-- Lab 05, PostgreSQL: let organizers who add themselves as Microsoft Entra administrators run the
-- facilitator scripts. global-event-deploy.ps1 runs it against the "checkout" database on every run.
-- The lab tables move to the NOLOGIN role lab_owner, and every Entra administrator (all are members of
-- azure_pg_admin) inherits lab_owner and lab_participant: they can then create and drop the lab index
-- (postgresql/facilitator/10-apply-fix.sql and 11-reset.sql) and rehearse with SET ROLE lab_participant.

-- PostgreSQL 16: the creating administrator keeps SET and INHERIT on the roles it creates.
SET createrole_self_grant = 'set, inherit';

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lab_owner') THEN
        CREATE ROLE lab_owner NOLOGIN;
    END IF;
END $$;

GRANT USAGE, CREATE ON SCHEMA payments TO lab_owner;
ALTER TABLE payments.payment OWNER TO lab_owner;
ALTER TABLE payments.scenario OWNER TO lab_owner;
GRANT lab_owner TO azure_pg_admin;
GRANT lab_participant TO azure_pg_admin;
