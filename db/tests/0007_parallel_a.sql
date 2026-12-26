-- Zwei Techniker wollen gleichzeitig das letzte Stück. Das hier ist Techniker A.
-- 1. Diese Datei in Terminal 1 starten
-- 2. Innerhalb von 20 Sekunden 0007_parallel_b.sql in Terminal 2 starten
-- Erwartet: A bekommt das Stück, B wartet und wird dann abgelehnt.
SET NOCOUNT ON;

-- Testdaten: genau 1 Stück auf Lager
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-PARALLEL', N'Heizung kaputt', @kunde_id);
DECLARE @auftrag_id int = SCOPE_IDENTITY();
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST-PARALLEL');
DECLARE @mitarbeiter_id int = SCOPE_IDENTITY();
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-PARALLEL', N'Letzte Pumpe', N'Stk', 120);
DECLARE @artikel_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'TEST-PARALLEL');
DECLARE @lagerort_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerbestand (artikel_id, lagerort_id, menge)
VALUES (@artikel_id, @lagerort_id, 1);

-- Die äußere Transaktion hält die Sperre 20 Sekunden lang fest
BEGIN TRAN;
EXEC dbo.material_entnehmen @auftrag_id = @auftrag_id, @artikel_id = @artikel_id,
    @mitarbeiter_id = @mitarbeiter_id, @lagerort_id = @lagerort_id, @menge = 1;
RAISERROR (N'A hat das letzte Stück. Jetzt B in Terminal 2 starten!', 0, 1) WITH NOWAIT;
WAITFOR DELAY '00:00:20';
COMMIT;

-- B bekommt kurz Zeit für seine Ablehnung
WAITFOR DELAY '00:00:03';

-- Kontrolle: bestand 0.000, belege 1
SELECT
    (SELECT menge FROM dbo.lagerbestand WHERE artikel_id = @artikel_id) AS bestand,
    (SELECT COUNT(*) FROM dbo.materialentnahme WHERE artikel_id = @artikel_id) AS belege;

-- Aufräumen
DELETE FROM dbo.lagerbewegung WHERE artikel_id = @artikel_id;
DELETE FROM dbo.materialentnahme WHERE artikel_id = @artikel_id;
DELETE FROM dbo.lagerbestand WHERE artikel_id = @artikel_id;
DELETE FROM dbo.auftrag WHERE auftrag_id = @auftrag_id;
DELETE FROM dbo.kunde WHERE kunde_id = @kunde_id;
DELETE FROM dbo.mitarbeiter WHERE mitarbeiter_id = @mitarbeiter_id;
DELETE FROM dbo.artikel WHERE artikel_id = @artikel_id;
DELETE FROM dbo.lagerort WHERE lagerort_id = @lagerort_id;
