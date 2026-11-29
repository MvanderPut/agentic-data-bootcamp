-- Azure SQL facilitator step 3: add one participant, or the participant group, to lab_participant.
-- Run in the user database as the Entra admin, once per participant (setup_lab.py does this for you):
--   python scripts/run_sql.py --engine sql --file sql/facilitator/03-add-participant.sql \
--     --var Participant="user01@contoso.onmicrosoft.com"
-- $(Participant) is a lab account's user principal name or an Entra group's display name.

IF DATABASE_PRINCIPAL_ID(N'$(Participant)') IS NULL
    CREATE USER [$(Participant)] FROM EXTERNAL PROVIDER;
ALTER ROLE lab_participant ADD MEMBER [$(Participant)];
GO
