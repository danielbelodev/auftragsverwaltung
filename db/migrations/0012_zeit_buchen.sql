-- Bucht Arbeitszeit auf einen Auftrag. Ohne @ende läuft die Buchung noch.
CREATE PROCEDURE dbo.zeit_buchen
    @auftrag_id int,
    @mitarbeiter_id int,
    @taetigkeitsart_id int,
    @beginn datetime2,
    @ende datetime2 = NULL,
    @taetigkeitsbeschreibung nvarchar(300) = NULL,
    @verrechenbar bit = 1
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @ist_abgeschlossen bit,
            @art_aktiv bit,
            @stundensatz decimal(19,4),
            @zeitbuchung_id int;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- UPDLOCK: auftrag_abschliessen nimmt dieselbe Sperre, einer von beiden wartet.
        -- Nur mit HOLDLOCK könnte nach der Prüfung auf laufende Buchungen noch eine dazukommen.
        SELECT @ist_abgeschlossen = s.ist_abgeschlossen
        FROM dbo.auftrag AS a WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN dbo.auftrag_status AS s ON s.status_code = a.status_code
        WHERE a.auftrag_id = @auftrag_id;

        IF @ist_abgeschlossen IS NULL
            THROW 50002, N'Der Auftrag existiert nicht.', 1;
        IF @ist_abgeschlossen = 1
            THROW 50003, N'Der Auftrag ist bereits abgeschlossen oder storniert.', 1;

        -- Der Stundensatz kommt aus der Tätigkeitsart, nicht vom Aufrufer
        SELECT @stundensatz = stundensatz, @art_aktiv = aktiv
        FROM dbo.taetigkeitsart
        WHERE taetigkeitsart_id = @taetigkeitsart_id;

        IF @art_aktiv IS NULL
            THROW 50010, N'Die Tätigkeitsart existiert nicht.', 1;
        IF @art_aktiv = 0
            THROW 50011, N'Die Tätigkeitsart ist nicht mehr aktiv.', 1;

        INSERT INTO dbo.zeitbuchung (auftrag_id, mitarbeiter_id, taetigkeitsart_id, beginn, ende,
                                     taetigkeitsbeschreibung, stundensatz, verrechenbar)
        VALUES (@auftrag_id, @mitarbeiter_id, @taetigkeitsart_id, @beginn, @ende,
                @taetigkeitsbeschreibung, @stundensatz, @verrechenbar);
        SET @zeitbuchung_id = SCOPE_IDENTITY();

        COMMIT TRANSACTION;

        SELECT @zeitbuchung_id AS zeitbuchung_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

-- Beendet eine laufende Zeitbuchung. Ohne @ende gilt der aktuelle Zeitpunkt.
CREATE PROCEDURE dbo.zeit_beenden
    @zeitbuchung_id int,
    @ende datetime2 = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- Prüfung und Änderung in einer Anweisung, deshalb braucht es keine eigene Sperre
    UPDATE dbo.zeitbuchung
    SET ende = COALESCE(@ende, SYSUTCDATETIME())
    WHERE zeitbuchung_id = @zeitbuchung_id AND ende IS NULL;

    IF @@ROWCOUNT = 0
        THROW 50012, N'Diese Zeitbuchung existiert nicht oder ist schon beendet.', 1;
END;
