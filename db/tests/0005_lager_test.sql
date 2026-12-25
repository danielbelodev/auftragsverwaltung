-- Testet 0005 (lagerbestand, lagerbewegung)
-- Erwartet: genau 6 Fehlermeldungen, am Ende wird alles zurückgerollt
SET XACT_ABORT OFF;  -- nach einem Fehler weitermachen
BEGIN TRAN;

-- Testdaten
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-1', N'Heizung kaputt', @kunde_id);
DECLARE @auftrag_id int = SCOPE_IDENTITY();
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST Techniker');
DECLARE @mitarbeiter_id int = SCOPE_IDENTITY();
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-1', N'Pumpe', N'Stk', 120);
DECLARE @artikel_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'TEST Lager');
DECLARE @lagerort_id int = SCOPE_IDENTITY();

-- Gültig: 10 Stück kommen rein (ohne Entnahme-Beleg)
INSERT INTO dbo.lagerbestand (artikel_id, lagerort_id, menge)
VALUES (@artikel_id, @lagerort_id, 10);
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, 10, N'ZUGANG');

-- Gültig: 3 Stück werden für den Auftrag entnommen
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, 3, 120);
DECLARE @materialentnahme_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, materialentnahme_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, @materialentnahme_id, -3, N'ENTNAHME');
UPDATE dbo.lagerbestand SET menge = menge - 3
WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id;

-- Ungültig: jedes Statement muss scheitern
-- 1: UQ_lagerbestand_artikel_lagerort
INSERT INTO dbo.lagerbestand (artikel_id, lagerort_id, menge)
VALUES (@artikel_id, @lagerort_id, 5);
-- 2: CK_lagerbestand_menge_nicht_negativ (nur 7 da, 8 entnehmen)
UPDATE dbo.lagerbestand SET menge = menge - 8
WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id;
-- 3: FK_lagerbestand_lagerort
INSERT INTO dbo.lagerbestand (artikel_id, lagerort_id, menge)
VALUES (@artikel_id, -1, 5);
-- 4: CK_lagerbewegung_menge_nicht_null
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, 0, N'INVENTUR');
-- 5: CK_lagerbewegung_bewegungsart
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, 1, N'GEKLAUT');
-- 6: FK_lagerbewegung_materialentnahme
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, materialentnahme_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, -1, -1, N'ENTNAHME');

-- Kontrolle: beide Werte müssen 7.000 sein
SELECT
    (SELECT menge FROM dbo.lagerbestand
     WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id) AS bestand,
    (SELECT SUM(menge) FROM dbo.lagerbewegung
     WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id) AS summe_bewegungen;

ROLLBACK;