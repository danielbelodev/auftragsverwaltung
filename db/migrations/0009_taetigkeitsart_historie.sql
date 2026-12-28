-- SQL Server merkt sich ab jetzt jede Änderung an taetigkeitsart.
-- Bestehende Sätze gelten rückwirkend ab 2000, weil ihr echter Beginn nicht bekannt ist.
ALTER TABLE dbo.taetigkeitsart ADD
    gueltig_ab datetime2 GENERATED ALWAYS AS ROW START HIDDEN NOT NULL
        CONSTRAINT DF_taetigkeitsart_gueltig_ab DEFAULT ('2000-01-01T00:00:00'),
    gueltig_bis datetime2 GENERATED ALWAYS AS ROW END HIDDEN NOT NULL
        CONSTRAINT DF_taetigkeitsart_gueltig_bis DEFAULT ('9999-12-31T23:59:59.9999999'),
    PERIOD FOR SYSTEM_TIME (gueltig_ab, gueltig_bis);
GO

ALTER TABLE dbo.taetigkeitsart
    SET (SYSTEM_VERSIONING = ON (HISTORY_TABLE = dbo.taetigkeitsart_historie));