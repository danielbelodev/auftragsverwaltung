-- Misst drei Abfragen mit und ohne die Indizes aus 0013. Braucht seed_gross.sql.
-- Interessant sind die "logical reads" und die Pläne (Seek oder Scan, Sort oder nicht).
-- Die Indizes werden nur in einer Transaktion gelöscht und durch das ROLLBACK wiederhergestellt.
-- Nur auf der Entwicklungsdatenbank ausführen, die Tabellen sind so lange gesperrt.
SET NOCOUNT ON;
SET XACT_ABORT ON;
GO
CREATE PROCEDURE #messen AS
BEGIN
    DECLARE @auftrag_id int = (SELECT auftrag_id FROM dbo.auftrag WHERE auftragsnummer = N'GEN-010000');
    DECLARE @artikel_id int = (SELECT artikel_id FROM dbo.artikel WHERE artikel_nummer = N'PU-100');
    DECLARE @lagerort_id int = (SELECT MIN(lagerort_id) FROM dbo.lagerort WHERE bezeichnung = N'Hauptlager');
    SET STATISTICS IO, PROFILE ON;

    PRINT N'--- 1: Kalkulation eines Auftrags';
    SELECT zeitkosten, materialkosten, gesamt
    FROM dbo.auftrag_kalkulation
    WHERE auftrag_id = @auftrag_id
    OPTION (RECOMPILE);

    PRINT N'--- 2: Prüfung auf laufende Zeitbuchungen';
    SELECT COUNT(*) AS laufende
    FROM dbo.zeitbuchung
    WHERE auftrag_id = @auftrag_id AND ende IS NULL
    OPTION (RECOMPILE);

    PRINT N'--- 3: Bestandsverlauf, nur der niedrigste Stand';
    SELECT MIN(bestand_danach) AS niedrigster_bestand
    FROM (SELECT SUM(menge) OVER (ORDER BY zeitpunkt, lagerbewegung_id ROWS UNBOUNDED PRECEDING) AS bestand_danach
          FROM dbo.lagerbewegung
          WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id) AS verlauf
    OPTION (RECOMPILE);

    SET STATISTICS IO, PROFILE OFF;
END;
GO

PRINT N'=== MIT INDIZES ===';
EXEC #messen;
GO

BEGIN TRAN;
DROP INDEX IX_zeitbuchung_auftrag_id ON dbo.zeitbuchung;
DROP INDEX IX_materialentnahme_auftrag_id ON dbo.materialentnahme;
DROP INDEX IX_lagerbewegung_artikel_id_lagerort_id_zeitpunkt ON dbo.lagerbewegung;
PRINT N'=== OHNE INDIZES ===';
EXEC #messen;
ROLLBACK;
GO
DROP PROCEDURE #messen;
