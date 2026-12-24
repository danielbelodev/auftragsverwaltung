CREATE TABLE dbo.mitarbeiter (
    mitarbeiter_id int NOT NULL IDENTITY(1,1),
    name nvarchar(100) NOT NULL,
    arbeitet_seit date NULL,
    position nvarchar(50) NULL,
    aktiv bit NOT NULL CONSTRAINT DF_mitarbeiter_aktiv DEFAULT(1),
    CONSTRAINT PK_mitarbeiter PRIMARY KEY (mitarbeiter_id)
);

CREATE TABLE dbo.artikel (
    artikel_id int NOT NULL IDENTITY(1, 1),
    artikel_nummer nvarchar(50) NOT NULL,
    bezeichnung nvarchar(200) NOT NULL,
    einheit nvarchar(10) NOT NULL,
    einkaufspreis decimal(19,4) NULL,
    verkaufspreis decimal(19,4) NOT NULL,
    aktiv bit NOT NULL CONSTRAINT DF_artikel_aktiv DEFAULT(1),
    CONSTRAINT PK_artikel PRIMARY KEY (artikel_id),
    CONSTRAINT UQ_artikel_artikel_nummer UNIQUE (artikel_nummer),
    CONSTRAINT CK_artikel_verkaufspreis_nicht_negativ CHECK(verkaufspreis >=0),
    CONSTRAINT CK_artikel_einkaufspreis_nicht_negativ CHECK (einkaufspreis >= 0)
);

CREATE TABLE dbo.lagerort (
    lagerort_id int NOT NULL IDENTITY(1,1),
    bezeichnung nvarchar(100) NOT NULL,
    CONSTRAINT PK_lagerort PRIMARY KEY (lagerort_id)
);

CREATE TABLE dbo.taetigkeitsart (
    taetigkeitsart_id int NOT NULL IDENTITY(1,1),
    bezeichnung nvarchar(100) NOT NULL,
    stundensatz decimal(19,4) NOT NULL,
    aktiv bit NOT NULL CONSTRAINT DF_taetigkeitsart_aktiv DEFAULT(1),
    CONSTRAINT PK_taetigkeitsart PRIMARY KEY (taetigkeitsart_id),
    CONSTRAINT UQ_taetigkeitsart_bezeichnung UNIQUE (bezeichnung),
    CONSTRAINT CK_taetigkeitsart_stundensatz_nicht_negativ CHECK (stundensatz >= 0)
);

CREATE TABLE dbo.auftrag_status (
    status_code nvarchar(20) NOT NULL,
    bezeichnung nvarchar(50) NOT NULL,
    sortierung tinyint NOT NULL,
    ist_abgeschlossen bit NOT NULL CONSTRAINT DF_auftrag_status_ist_abgeschlossen DEFAULT(0),
    CONSTRAINT PK_auftrag_status PRIMARY KEY (status_code)
);

INSERT INTO dbo.auftrag_status (status_code, bezeichnung, sortierung, ist_abgeschlossen)
VALUES (N'offen',         N'Offen',         1, 0),
       (N'in_arbeit',     N'In Arbeit',     2, 0),
       (N'abgeschlossen', N'Abgeschlossen', 3, 1),
       (N'storniert',     N'Storniert',     4, 1);