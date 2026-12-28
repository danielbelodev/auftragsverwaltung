-- Testet 0009 (Historie für taetigkeitsart)
-- Erwartet: 2 Zeilen mit OK, keine mit FEHLER, am Ende wird alles zurückgerollt
SET NOCOUNT ON;
BEGIN TRAN;

INSERT INTO dbo.taetigkeitsart (bezeichnung, stundensatz) VALUES (N'TEST Montage', 85);
DECLARE @id int = SCOPE_IDENTITY();
UPDATE dbo.taetigkeitsart SET stundensatz = 100 WHERE taetigkeitsart_id = @id;

IF EXISTS (SELECT 1 FROM dbo.taetigkeitsart WHERE taetigkeitsart_id = @id AND stundensatz = 100)
    PRINT N'OK 1: aktuell gilt 100';
ELSE
    PRINT N'FEHLER 1: neuer Satz fehlt';

IF EXISTS (SELECT 1 FROM dbo.taetigkeitsart_historie WHERE taetigkeitsart_id = @id AND stundensatz = 85)
    PRINT N'OK 2: alter Satz 85 steht in der Historie';
ELSE
    PRINT N'FEHLER 2: alter Satz ist verloren';

ROLLBACK;