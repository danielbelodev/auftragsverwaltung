-- Eigener User für die API: darf lesen und Prozeduren ausführen, sonst nichts.
-- $ApiPasswort$ setzt der Migrator ein, das Passwort steht nicht im Repo.
IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = N'auftrag_api')
    CREATE LOGIN auftrag_api WITH PASSWORD = N'$ApiPasswort$';
CREATE USER auftrag_api FOR LOGIN auftrag_api;

CREATE ROLE api_rolle;
GRANT SELECT, EXECUTE ON SCHEMA::dbo TO api_rolle;
ALTER ROLE api_rolle ADD MEMBER auftrag_api;