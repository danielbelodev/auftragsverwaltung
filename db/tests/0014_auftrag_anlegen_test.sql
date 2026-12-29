-- Testet 0014 (Prozedur auftrag_anlegen)
-- Erwartet: 6 Zeilen mit OK, keine mit FEHLER
-- Die Testdaten werden am Ende gelöscht, gezogene Nummern bleiben verbraucht.
SET NOCOUNT ON;

-- Testdaten
INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
INSERT INTO dbo.kunde (name, aktiv) VALUES (N'TEST Kunde alt', 0);
DECLARE @kunde_alt_id int = SCOPE_IDENTITY();
DECLARE @neu TABLE (auftrag_id int, auftragsnummer nvarchar(20));

-- Gültig
INSERT INTO @neu EXEC dbo.auftrag_anlegen @kunde_id = @kunde_id, @titel = N'TEST eins';
INSERT INTO @neu EXEC dbo.auftrag_anlegen @kunde_id = @kunde_id, @titel = N'TEST zwei', @beschreibung = N'Mit Text';
-- 1: beide sind offen und haben ein Anlagedatum
IF (SELECT COUNT(*) FROM dbo.auftrag AS a INNER JOIN @neu AS n ON n.auftrag_id = a.auftrag_id
    WHERE a.kunde_id = @kunde_id AND a.status_code = N'offen'
      AND a.angelegt_am IS NOT NULL AND a.beendet_am IS NULL) = 2
    PRINT N'OK 1: zwei offene Aufträge angelegt';
ELSE
    PRINT N'FEHLER 1: Aufträge fehlen oder sind nicht offen';
-- 2: verschiedene Nummern im Format Jahr-Nummer
IF (SELECT COUNT(DISTINCT auftragsnummer) FROM @neu
    WHERE auftragsnummer LIKE N'[0-9][0-9][0-9][0-9]-[0-9][0-9][0-9][0-9]%') = 2
    PRINT N'OK 2: zwei verschiedene Auftragsnummern';
ELSE
    PRINT N'FEHLER 2: Nummern sind gleich oder haben das falsche Format';

-- Ungültig: jeder Aufruf muss mit der erwarteten Fehlernummer scheitern
-- 3: Kunde gibt es nicht
BEGIN TRY
    EXEC dbo.auftrag_anlegen @kunde_id = -1, @titel = N'TEST';
    PRINT N'FEHLER 3: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50013, N'OK 3: ', N'FEHLER 3: '), ERROR_MESSAGE());
END CATCH;
-- 4: Kunde ist inaktiv
BEGIN TRY
    EXEC dbo.auftrag_anlegen @kunde_id = @kunde_alt_id, @titel = N'TEST';
    PRINT N'FEHLER 4: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50014, N'OK 4: ', N'FEHLER 4: '), ERROR_MESSAGE());
END CATCH;
-- 5: Titel besteht nur aus Leerzeichen
BEGIN TRY
    EXEC dbo.auftrag_anlegen @kunde_id = @kunde_id, @titel = N'   ';
    PRINT N'FEHLER 5: Aufruf ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 50015, N'OK 5: ', N'FEHLER 5: '), ERROR_MESSAGE());
END CATCH;

-- 6: die abgelehnten Aufrufe haben nichts hinterlassen
IF (SELECT COUNT(*) FROM dbo.auftrag WHERE kunde_id IN (@kunde_id, @kunde_alt_id)) = 2
    PRINT N'OK 6: genau zwei Aufträge vorhanden';
ELSE
    PRINT N'FEHLER 6: falsche Anzahl Aufträge';

-- Aufräumen
DELETE FROM dbo.auftrag WHERE kunde_id IN (@kunde_id, @kunde_alt_id);
DELETE FROM dbo.kunde WHERE kunde_id IN (@kunde_id, @kunde_alt_id);