-- Least-privilege roles. Replace the example users and passwords before any real use.
CREATE ROLE IF NOT EXISTS registry_readonly, registry_dataentry, registry_admin;

-- Analysts see reporting views only, not raw tables.
GRANT SELECT ON ngo_registry.v_active_beneficiaries TO registry_readonly;

-- Data entry can add and edit records but cannot delete them or read the audit trail.
GRANT SELECT, INSERT, UPDATE ON ngo_registry.person       TO registry_dataentry;
GRANT SELECT, INSERT, UPDATE ON ngo_registry.household    TO registry_dataentry;
GRANT SELECT, INSERT, UPDATE ON ngo_registry.enrolment    TO registry_dataentry;
GRANT SELECT, INSERT, UPDATE ON ngo_registry.intervention TO registry_dataentry;
GRANT SELECT ON ngo_registry.district  TO registry_dataentry;
GRANT SELECT ON ngo_registry.community TO registry_dataentry;
GRANT SELECT ON ngo_registry.programme TO registry_dataentry;
GRANT SELECT ON ngo_registry.staff     TO registry_dataentry;

GRANT ALL PRIVILEGES ON ngo_registry.* TO registry_admin;

-- Example accounts (uncomment and set real passwords):
-- CREATE USER 'analyst1'@'localhost'   IDENTIFIED BY 'change-me';
-- GRANT registry_readonly TO 'analyst1'@'localhost';
-- SET DEFAULT ROLE registry_readonly FOR 'analyst1'@'localhost';
