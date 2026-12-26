-- Entnimmt Material für einen Auftrag: Beleg, Bewegung und Bestand in einer Transaktion.
CREATE PROCEDURE dbo.material_entnehmen
    @auftrag_id int,
    @artikel_id int,
    @mitarbeiter_id int,
    @lagerort_id int,
    @menge decimal(12,3)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @ist_abgeschlossen bit,
            @artikel_aktiv bit,
            @einzelpreis decimal(19,4),
            @bestand decimal(12,3),
            @materialentnahme_id int,
            @meldung nvarchar(200);

    BEGIN TRY
        BEGIN TRANSACTION;

        IF @menge IS NULL OR @menge <= 0
            THROW 50001, N'Die Menge muss größer als 0 sein.', 1;

        -- HOLDLOCK: Der Auftrag kann nicht abgeschlossen werden, während wir buchen
        SELECT @ist_abgeschlossen = s.ist_abgeschlossen
        FROM dbo.auftrag AS a WITH (HOLDLOCK)
        INNER JOIN dbo.auftrag_status AS s ON s.status_code = a.status_code
        WHERE a.auftrag_id = @auftrag_id;

        IF @ist_abgeschlossen IS NULL
            THROW 50002, N'Der Auftrag existiert nicht.', 1;
        IF @ist_abgeschlossen = 1
            THROW 50003, N'Der Auftrag ist bereits abgeschlossen oder storniert.', 1;

        -- Der Preis kommt aus dem Artikel, nicht vom Aufrufer
        SELECT @einzelpreis = verkaufspreis, @artikel_aktiv = aktiv
        FROM dbo.artikel
        WHERE artikel_id = @artikel_id;

        IF @artikel_aktiv IS NULL
            THROW 50004, N'Der Artikel existiert nicht.', 1;
        IF @artikel_aktiv = 0
            THROW 50005, N'Der Artikel ist nicht mehr aktiv.', 1;

        -- UPDLOCK: Wer gleichzeitig denselben Bestand entnehmen will, wartet hier
        SELECT @bestand = menge
        FROM dbo.lagerbestand WITH (UPDLOCK, HOLDLOCK)
        WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id;

        IF @bestand IS NULL
            THROW 50006, N'Der Artikel wird an diesem Lagerort nicht geführt.', 1;
        IF @bestand < @menge
        BEGIN
            SET @meldung = CONCAT(N'Zu wenig Bestand: ', @bestand, N' vorhanden, ', @menge, N' angefordert.');
            THROW 50007, @meldung, 1;
        END;

        -- 1. Beleg am Auftrag
        INSERT INTO dbo.materialentnahme (auftrag_id, artikel_id, mitarbeiter_id, lagerort_id, menge, einzelpreis)
        VALUES (@auftrag_id, @artikel_id, @mitarbeiter_id, @lagerort_id, @menge, @einzelpreis);
        SET @materialentnahme_id = SCOPE_IDENTITY();

        -- 2. Bewegung im Journal (negativ = Abgang)
        INSERT INTO dbo.lagerbewegung (artikel_id, lagerort_id, materialentnahme_id, menge, bewegungsart)
        VALUES (@artikel_id, @lagerort_id, @materialentnahme_id, -@menge, N'ENTNAHME');

        -- 3. Bestand verringern
        UPDATE dbo.lagerbestand
        SET menge = menge - @menge
        WHERE artikel_id = @artikel_id AND lagerort_id = @lagerort_id;

        COMMIT TRANSACTION;

        SELECT @materialentnahme_id AS materialentnahme_id;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
