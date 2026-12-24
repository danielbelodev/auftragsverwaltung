-- Testet 0001 (kunde) und 0002 (Stammdaten)
-- Erwartet: genau 8 Fehlermeldungen, am Ende wird alles zurückgerollt
SET XACT_ABORT OFF;  -- nach einem Fehler weitermachen
BEGIN TRAN;

-- Gültig: muss alles klappen
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST Techniker');
INSERT INTO dbo.lagerort (bezeichnung) VALUES (N'TEST Lager');
-- Grenzfälle: verkaufspreis 0 und einkaufspreis NULL sind erlaubt
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-1', N'Pumpe', N'Stk', 0);
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz)
VALUES (N'TEST Montage', 85);

-- Ungültig: jedes INSERT muss scheitern
-- 1: Spalte name darf nicht NULL sein
INSERT INTO dbo.kunde (name) VALUES (NULL);
-- 2: UQ_artikel_artikel_nummer
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-1', N'Doppelt', N'Stk', 10);
-- 3: CK_artikel_verkaufspreis_nicht_negativ
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis)
VALUES (N'TEST-2', N'Negativ', N'Stk', -5);
-- 4: Spalte aktiv darf nicht NULL sein, trotz Default
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, verkaufspreis, aktiv)
VALUES (N'TEST-3', N'Ohne Flag', N'Stk', 10, NULL);
-- 5: UQ_taetigkeitsart_bezeichnung
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz)
VALUES (N'TEST Montage', 90);
-- 6: CK_taetigkeitsart_stundensatz_nicht_negativ
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz)
VALUES (N'TEST Negativ', -1);
-- 7: PK_auftrag_status
INSERT INTO dbo.auftrag_status (status_code, bezeichnung, sortierung)
VALUES (N'offen', N'Doppelt', 9);
-- 8: CK_artikel_einkaufspreis_nicht_negativ
INSERT INTO dbo.artikel (artikel_nummer, bezeichnung, einheit, einkaufspreis, verkaufspreis)
VALUES (N'TEST-4', N'EK negativ', N'Stk', -1, 10);

-- Kontrolle: je genau 1 Zeile, aktiv = 1
SELECT artikel_nummer, aktiv FROM dbo.artikel WHERE artikel_nummer LIKE N'TEST%';
SELECT bezeichnung, aktiv FROM dbo.taetigkeitsart WHERE bezeichnung LIKE N'TEST%';
-- Kontrolle: 4 Zeilen, abgeschlossen und storniert mit 1
SELECT * FROM dbo.auftrag_status ORDER BY sortierung;

ROLLBACK;