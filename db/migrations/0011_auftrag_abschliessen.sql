-- Schließt einen Auftrag ab oder storniert ihn. Setzt Status und Enddatum immer zusammen.
CREATE PROCEDURE dbo.auftrag_abschliessen
    @auftrag_id int,
    @status_code nvarchar(20) = N'abgeschlossen'  -- oder N'storniert'
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @ist_abgeschlossen bit;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF NOT EXISTS (SELECT 1 FROM dbo.auftrag_status
                       WHERE status_code = @status_code AND ist_abgeschlossen = 1)
            THROW 50008, N'Mit diesem Status kann man einen Auftrag nicht abschließen.', 1;

        -- UPDLOCK: Niemand kann den Auftrag gleichzeitig ändern
        SELECT @ist_abgeschlossen = s.ist_abgeschlossen
        FROM dbo.auftrag AS a WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.auftrag_status AS s ON s.status_code = a.status_code
        WHERE a.auftrag_id = @auftrag_id;

        IF @ist_abgeschlossen IS NULL
            THROW 50002, N'Der Auftrag existiert nicht.', 1;
        IF @ist_abgeschlossen = 1
            THROW 50003, N'Der Auftrag ist bereits abgeschlossen oder storniert.', 1;

        IF EXISTS (SELECT 1 FROM dbo.zeitbuchung
                   WHERE auftrag_id = @auftrag_id AND ende IS NULL)
            THROW 50009, N'Es läuft noch eine Zeitbuchung.', 1;

        UPDATE dbo.auftrag
        SET status_code = @status_code,
            beendet_am = SYSUTCDATETIME()
        WHERE auftrag_id = @auftrag_id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;