CREATE TABLE dbo.zeitbuchung (
    zeitbuchung_id int NOT NULL IDENTITY(1,1),
    auftrag_id int NOT NULL,
    mitarbeiter_id int NOT NULL,
    taetigkeitsart_id int NOT NULL,
    beginn datetime2 NOT NULL,
    ende datetime2 NULL,
    taetigkeitsbeschreibung nvarchar(300),
    stundensatz decimal(19,4) NOT NULL,
    verrechenbar bit NOT NULL CONSTRAINT DF_zeitbuchung_verrechenbar DEFAULT(1),

    CONSTRAINT PK_zeitbuchung PRIMARY KEY (zeitbuchung_id),
    CONSTRAINT FK_zeitbuchung_auftrag FOREIGN KEY (auftrag_id)
        REFERENCES dbo.auftrag (auftrag_id),
    CONSTRAINT FK_zeitbuchung_mitarbeiter FOREIGN KEY (mitarbeiter_id)
        REFERENCES dbo.mitarbeiter (mitarbeiter_id),
    CONSTRAINT FK_zeitbuchung_taetigkeitsart FOREIGN KEY (taetigkeitsart_id)
        REFERENCES dbo.taetigkeitsart (taetigkeitsart_id),
    CONSTRAINT CK_zeitbuchung_ende_nach_beginn CHECK (ende IS NULL OR ende > beginn),
    CONSTRAINT CK_zeitbuchung_stundensatz_nicht_negativ CHECK (stundensatz >= 0)
);

CREATE TABLE dbo.materialentnahme (
    materialentnahme_id int NOT NULL IDENTITY(1,1),
    auftrag_id int NOT NULL,
    artikel_id int NOT NULL,
    mitarbeiter_id int NOT NULL,
    lagerort_id int NOT NULL,
    menge decimal(12,3) NOT NULL,
    einzelpreis decimal(19,4) NOT NULL,
    zeitpunkt datetime2 NOT NULL CONSTRAINT DF_materialentnahme_zeitpunkt DEFAULT(SYSUTCDATETIME()),

    CONSTRAINT PK_materialentnahme PRIMARY KEY (materialentnahme_id),
    CONSTRAINT FK_materialentnahme_auftrag FOREIGN KEY (auftrag_id)
        REFERENCES dbo.auftrag (auftrag_id),
    CONSTRAINT FK_materialentnahme_artikel FOREIGN KEY (artikel_id)
        REFERENCES dbo.artikel (artikel_id),
    CONSTRAINT FK_materialentnahme_mitarbeiter FOREIGN KEY (mitarbeiter_id)
        REFERENCES dbo.mitarbeiter (mitarbeiter_id),
    CONSTRAINT FK_materialentnahme_lagerort FOREIGN KEY (lagerort_id)
        REFERENCES dbo.lagerort (lagerort_id),
    CONSTRAINT CK_materialentnahme_menge_positiv CHECK (menge > 0),
    CONSTRAINT CK_materialentnahme_einzelpreis_nicht_negativ CHECK (einzelpreis >= 0)
);