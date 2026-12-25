CREATE TABLE dbo.lagerbestand (
    lagerbestand_id int NOT NULL IDENTITY(1,1),
    artikel_id int NOT NULL,
    lagerort_id int NOT NULL,
    menge decimal(12,3) NOT NULL,

    CONSTRAINT PK_lagerbestand PRIMARY KEY (lagerbestand_id),
    CONSTRAINT UQ_lagerbestand_artikel_lagerort UNIQUE (artikel_id, lagerort_id),
    CONSTRAINT FK_lagerbestand_artikel FOREIGN KEY (artikel_id)
        REFERENCES dbo.artikel (artikel_id),
    CONSTRAINT FK_lagerbestand_lagerort FOREIGN KEY (lagerort_id)
        REFERENCES dbo.lagerort (lagerort_id),
    CONSTRAINT CK_lagerbestand_menge_nicht_negativ CHECK (menge >= 0)
);

CREATE TABLE dbo.lagerbewegung (
    lagerbewegung_id int NOT NULL IDENTITY(1,1),
    artikel_id int NOT NULL,
    lagerort_id int NOT NULL,
    materialentnahme_id int NULL,
    menge decimal(12,3) NOT NULL,
    zeitpunkt datetime2 NOT NULL CONSTRAINT DF_lagerbewegung_zeitpunkt DEFAULT(SYSUTCDATETIME()),
    bewegungsart nvarchar(20) NOT NULL,

    CONSTRAINT PK_lagerbewegung PRIMARY KEY (lagerbewegung_id),
    CONSTRAINT FK_lagerbewegung_artikel FOREIGN KEY (artikel_id)
        REFERENCES dbo.artikel (artikel_id),
    CONSTRAINT FK_lagerbewegung_lagerort FOREIGN KEY (lagerort_id)
        REFERENCES dbo.lagerort (lagerort_id),
    CONSTRAINT FK_lagerbewegung_materialentnahme FOREIGN KEY (materialentnahme_id)
        REFERENCES dbo.materialentnahme (materialentnahme_id),
    CONSTRAINT CK_lagerbewegung_menge_nicht_null CHECK (menge <> 0),
    CONSTRAINT CK_lagerbewegung_bewegungsart CHECK (bewegungsart IN
        (N'ZUGANG', N'ENTNAHME', N'RETOURE', N'INVENTUR', N'UMLAGERUNG', N'BRUCH'))
);