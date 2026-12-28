-- Testet 0008 (View auftrag_kalkulation)
-- Erwartet: 3 Zeilen mit OK, keine mit FEHLER, am Ende wird alles zurückgerollt
SET NOCOUNT ON;
BEGIN TRAN;

-- Testdaten
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-0008-A', N'Mit Zeit und Material', @kunde_id);
DECLARE @auftrag_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id)
VALUES (N'TEST-0008-B', N'Noch leer', @kunde_id);
DECLARE @auftrag_leer_id int = SCOPE_IDENTITY();
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST Techniker');
DECLARE @mitarbeiter_id int = SCOPE_IDENTITY();
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz) VALUES (N'TEST Montage', 80);
DECLARE @taetigkeitsart_id int = SCOPE_IDENTITY();
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-0008', N'Pumpe', N'Stk', 100);
DECLARE @artikel_id int = SCOPE_IDENTITY();
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'TEST Lager');
DECLARE @lagerort_id int = SCOPE_IDENTITY();

-- Zählt: 60 min + 45 min zu je 80 = 140
-- Zählt nicht: nicht verrechenbar, läuft noch
INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz, verrechenbar)
VALUES (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T08:00:00', '2026-01-02T09:00:00', 80, 1),
       (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T09:00:00', '2026-01-02T09:45:00', 80, 1),
       (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T10:00:00', '2026-01-02T12:00:00', 80, 0),
       (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, '2026-01-02T13:00:00', NULL, 80, 1);

-- 2 x 100 + 1.5 x 100 = 350
INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, 2, 100),
       (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, 1.5, 100);

-- 1: richtige Summen, nichts doppelt gezählt
IF EXISTS (SELECT 1 FROM dbo.auftrag_kalkulation
           WHERE auftrag_id = @auftrag_id AND zeitkosten = 140 AND materialkosten = 350 AND gesamt = 490)
    PRINT N'OK 1: Zeit 140, Material 350, gesamt 490';
ELSE
    PRINT N'FEHLER 1: Summen stimmen nicht';

-- 2: Auftrag ohne Buchungen erscheint mit 0
IF EXISTS (SELECT 1 FROM dbo.auftrag_kalkulation WHERE auftrag_id = @auftrag_leer_id AND gesamt = 0)
    PRINT N'OK 2: leerer Auftrag hat 0';
ELSE
    PRINT N'FEHLER 2: leerer Auftrag fehlt oder ist nicht 0';

-- 3: neue Preise ändern alte Buchungen nicht
UPDATE dbo.taetigkeitsart SET stundensatz = 999 WHERE taetigkeitsart_id = @taetigkeitsart_id;
UPDATE dbo.artikel SET verkaufspreis = 999 WHERE artikel_id = @artikel_id;
IF EXISTS (SELECT 1 FROM dbo.auftrag_kalkulation WHERE auftrag_id = @auftrag_id AND gesamt = 490)
    PRINT N'OK 3: nach Preiserhöhung immer noch 490';
ELSE
    PRINT N'FEHLER 3: alte Buchung hat sich geändert';

ROLLBACK;