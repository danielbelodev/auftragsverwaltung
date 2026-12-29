-- Fortlaufende Nummer für auftragsnummer. NO CACHE vermeidet große Sprünge nach einem Neustart.
-- Beginnt bei 1001, weil die Beispieldaten 2026-0001 bis 2026-0003 verwenden.
CREATE SEQUENCE dbo.auftragsnummer_folge AS int START WITH 1001 INCREMENT BY 1 NO CACHE;
GO

-- Legt einen offenen Auftrag an und vergibt die Auftragsnummer, z. B. 2026-1001.
CREATE PROCEDURE dbo.auftrag_anlegen
    @kunde_id int,
    @titel nvarchar(100),
    @beschreibung nvarchar(300) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @kunde_aktiv bit, @nummer int, @auftragsnummer nvarchar(20);

    IF NULLIF(TRIM(@titel), N'') IS NULL
        THROW 50015, N'Der Titel darf nicht leer sein.', 1;

    Select @kunde_aktiv = aktiv
    FROM dbo.kunde
    WHERE kunde_id = @kunde_id;

    IF  @kunde_aktiv IS NULL
        THROW 50013, N'Der Kunde existiert nicht.', 1;
    IF @kunde_aktiv = 0
        THROW 50014, N'Der Kunde ist nicht mehr aktiv.', 1;

    SET @nummer = NEXT VALUE FOR dbo.auftragsnummer_folge;
    SET @auftragsnummer = CONCAT(YEAR(SYSUTCDATETIME()), N'-', FORMAT(@nummer, '0000'));

    -- LÜCKE 2: INSERT in dbo.auftrag mit auftragsnummer, titel, beschreibung, kunde_id
    INSERT INTO dbo.auftrag(auftragsnummer, titel, beschreibung, kunde_id)
    VALUES (@auftragsnummer, @titel, @beschreibung, @kunde_id);

    SELECT CAST(SCOPE_IDENTITY() AS int) AS auftrag_id, @auftragsnummer AS auftragnummer;
END;