-- Testet 0010 (Rundung in auftrag_kalkulation)
-- Erwartet: 2 Zeilen mit OK, keine mit FEHLER, am Ende wird alles zurückgerollt
SET NOCOUNT ON;
BEGIN TRAN;

-- Testdaten
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id) VALUES (N'TEST-0010-A', N'3 x 20 min', @kunde_id);
DECLARE @a_id int = SCOPE_IDENTITY();
INSERT INTO dbo.auftrag (auftragsnummer, titel, kunde_id) VALUES (N'TEST-0010-B', N'1 x 10 min', @kunde_id);
DECLARE @b_id int = SCOPE_IDENTITY();
INSERT INTO dbo.mitarbeiter (name) VALUES (N'TEST Techniker');
DECLARE @mitarbeiter_id int = SCOPE_IDENTITY();
INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz) VALUES (N'TEST Montage', 85);
DECLARE @art_id int = SCOPE_IDENTITY();

INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende, stundensatz)
VALUES (@a_id, @mitarbeiter_id, @art_id, '2026-01-02T08:00:00', '2026-01-02T08:20:00', 85),
       (@a_id, @mitarbeiter_id, @art_id, '2026-01-02T09:00:00', '2026-01-02T09:20:00', 85),
       (@a_id, @mitarbeiter_id, @art_id, '2026-01-02T10:00:00', '2026-01-02T10:20:00', 85),
       (@b_id, @mitarbeiter_id, @art_id, '2026-01-02T08:00:00', '2026-01-02T08:10:00', 85);

-- 1: 3 x 20 min sind genau 1 Stunde
DECLARE @a decimal(19,6) = (SELECT gesamt FROM dbo.auftrag_kalkulation WHERE auftrag_id = @a_id);
PRINT CONCAT(IIF(@a = 85, N'OK', N'FEHLER'), N' 1: erwartet 85, ist ', @a);
-- 2: 10 min = 14,1666... wird auf Cent gerundet
DECLARE @b decimal(19,6) = (SELECT gesamt FROM dbo.auftrag_kalkulation WHERE auftrag_id = @b_id);
PRINT CONCAT(IIF(@b = 14.17, N'OK', N'FEHLER'), N' 2: erwartet 14.17, ist ', @b);

ROLLBACK;