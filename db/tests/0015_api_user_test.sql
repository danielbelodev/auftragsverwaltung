-- Testet 0015 (Rechte von auftrag_api)
-- Erwartet: 5 Zeilen mit OK, keine mit FEHLER
SET NOCOUNT ON;

INSERT INTO dbo.kunde (name) VALUES (N'TEST Kunde');
DECLARE @kunde_id int = SCOPE_IDENTITY();
DECLARE @neu TABLE (auftrag_id int, auftragsnummer nvarchar(20));
DECLARE @anzahl int;

EXECUTE AS USER = N'auftrag_api';  -- ab hier mit den Rechten der API

-- Erlaubt
BEGIN TRY
    SELECT @anzahl = COUNT(*) FROM dbo.auftrag_kalkulation;
    PRINT N'OK 1: Lesen geht';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'FEHLER 1: ', ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    INSERT INTO @neu EXEC dbo.auftrag_anlegen @kunde_id = @kunde_id, @titel = N'TEST';
    PRINT N'OK 2: Prozedur ausführen geht';
END TRY
BEGIN CATCH
    PRINT CONCAT(N'FEHLER 2: ', ERROR_MESSAGE());
END CATCH;

-- Verboten (229 = keine Berechtigung). WHERE 1 = 0: trifft nie eine Zeile
BEGIN TRY
    UPDATE dbo.lagerbestand SET menge = 0 WHERE 1 = 0;
    PRINT N'FEHLER 3: UPDATE ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 229, N'OK 3: ', N'FEHLER 3: '), ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    INSERT INTO dbo.kunde (name) SELECT N'TEST' WHERE 1 = 0;
    PRINT N'FEHLER 4: INSERT ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 229, N'OK 4: ', N'FEHLER 4: '), ERROR_MESSAGE());
END CATCH;
BEGIN TRY
    DELETE FROM dbo.auftrag WHERE 1 = 0;
    PRINT N'FEHLER 5: DELETE ging durch';
END TRY
BEGIN CATCH
    PRINT CONCAT(IIF(ERROR_NUMBER() = 229, N'OK 5: ', N'FEHLER 5: '), ERROR_MESSAGE());
END CATCH;

REVERT;  -- wieder sa

-- Aufräumen
DELETE FROM dbo.auftrag WHERE kunde_id = @kunde_id;
DELETE FROM dbo.kunde WHERE kunde_id = @kunde_id;