-- Testet 0004 (zeitbuchung, materialentnahme)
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
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz) VALUES (N'TEST Montage', 85);
DECLARE @taetigkeitsart_id int = SCOPE_IDENTITY();
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-1', N'Pumpe', N'Stk', 120);
DECLARE @artikel_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'TEST Lager');
DECLARE @lagerort_id int = SCOPE_IDENTITY();

-- Gültig: laufende Buchung ohne ende, Entnahme mit Kommamenge
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, stundensatz)
VALUES (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T08:00:00', 85);
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, 2.5, 120);

-- Ungültig: jedes INSERT muss scheitern
-- 1: CK_zeitbuchung_ende_nach_beginn (ende = beginn)
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
VALUES (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T08:00:00', '2026-01-02T08:00:00', 85);
-- 2: CK_zeitbuchung_stundensatz_nicht_negativ
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, stundensatz)
VALUES (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T08:00:00', -1);
-- 3: FK_zeitbuchung_auftrag
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, stundensatz)
VALUES (-1, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T08:00:00', 85);
-- 4: CK_materialentnahme_menge_positiv
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, 0, 120);
-- 5: CK_materialentnahme_einzelpreis_nicht_negativ
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, 1, -5);
-- 6: FK_materialentnahme_lagerort
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, -1, 1, 120);

-- Kontrolle: 1 Zeile, ende NULL, verrechenbar 1
SELECT beginn, ende, stundensatz, verrechenbar FROM dbo.zeitbuchung WHERE auftrag_id = @auftrag_id;
-- Kontrolle: 1 Zeile, menge 2.500, zeitpunkt gefüllt
SELECT menge, einzelpreis, zeitpunkt FROM dbo.materialentnahme WHERE auftrag_id = @auftrag_id;

ROLLBACK;