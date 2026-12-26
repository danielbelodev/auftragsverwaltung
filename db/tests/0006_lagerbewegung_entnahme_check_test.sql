-- Testet 0006 (Entnahme nur mit Beleg und negativer Menge)
-- Erwartet: genau 2 Fehlermeldungen, am Ende wird alles zurückgerollt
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
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, 3, 120);
DECLARE @materialentnahme_id int = SCOPE_IDENTITY();

-- Gültig: Entnahme mit Beleg, Bruch ohne Beleg
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, materialentnahme_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, @materialentnahme_id, -3, N'ENTNAHME');
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, -1, N'BRUCH');

-- Ungültig: beide müssen an CK_lagerbewegung_entnahme_mit_beleg scheitern
-- 1: Entnahme ohne Beleg
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, -3, N'ENTNAHME');
-- 2: Entnahme mit positiver Menge
INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, materialentnahme_id, menge, bewegungsart)
VALUES (@artikel_id, @lagerort_id, @materialentnahme_id, 3, N'ENTNAHME');

-- Kontrolle: 2 Zeilen (ENTNAHME -3.000, BRUCH -1.000)
SELECT bewegungsart, menge FROM dbo.lagerbewegung WHERE artikel_id = @artikel_id;

ROLLBACK;
