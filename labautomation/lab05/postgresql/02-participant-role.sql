-- Lab 05, PostgreSQL: least-privilege permissions for participants.
-- global-event-deploy.ps1 runs it as the Entra admin against the "checkout" database on every run, then
-- creates a login for every event participant and grants it lab_participant.
-- Participants can read data, plans and statement statistics, and create hypothetical (hypopg)
-- indexes in their own session. They cannot change schema or data.

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'lab_participant') THEN
        CREATE ROLE lab_participant NOLOGIN;
    END IF;
END $$;

GRANT CONNECT ON DATABASE checkout TO lab_participant;
GRANT USAGE ON SCHEMA payments TO lab_participant;
GRANT SELECT ON ALL TABLES IN SCHEMA payments TO lab_participant;
GRANT pg_read_all_stats TO lab_participant;

GRANT lab_participant TO CURRENT_USER;

SELECT r.rolname AS role, m.rolname AS member
FROM pg_auth_members am
JOIN pg_roles r ON r.oid = am.roleid
JOIN pg_roles m ON m.oid = am.member
WHERE r.rolname IN ('lab_participant', 'pg_read_all_stats');
