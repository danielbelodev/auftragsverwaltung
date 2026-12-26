-- Techniker B, wird gestartet, während 0007_parallel_a.sql läuft.
-- Erwartet: wartet einige Sekunden, dann "OK: Zu wenig Bestand ..."
SET NOCOUNT ON;

DECLARE @auftrag_id int = (SELECT auftrag_id FROM dbo.auftrag WHERE auftragsnummer = N'TEST-PARALLEL');
DECLARE @artikel_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'TEST-PARALLEL');
DECLARE @mitarbeiter_id int = (SELECT MAX(mitarbeiter_id) FROM dbo.mitarbeiter WHERE name = N'TEST-PARALLEL');
DECLARE @lagerort_id int = (SELECT MAX(lagerort_id) FROM dbo.lagerort WHERE bezeichnung = N'TEST-PARALLEL');
DECLARE @start datetime2 = SYSUTCDATETIME();

BEGIN TRY
    EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = @artikel_id,
        @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 1;
    PRINT N'FEHLER: B hat auch ein Stück bekommen';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50007, N'OK: ', N'FEHLER: '), ERROR_MESSAGE());
END CATCH;
PRINT CONCAT(N'Gewartet: ', DATEDIFF(second, @start, SYSUTCDATETIME()), N' Sekunden');
