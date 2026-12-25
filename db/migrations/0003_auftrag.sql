CREATE TABLE dbo.auftrag (
    auftrag_id int NOT NULL IDENTITY(1,1),
    auftragsnummer nvarchar(20) NOT NULL,
    titel nvarchar(100) NOT NULL,
    beschreibung nvarchar(300) NULL,
    kunde_id int NOT NULL,
    angelegt_am datetime2 NOT NULL CONSTRAINT DF_auftrag_angelegt_am DEFAULT(SYSUTCDATETIME()),
    beendet_am datetime2 NULL,
    status_code nvarchar(20) NOT NULL CONSTRAINT DF_auftrag_status_code DEFAULT(N'offen'),

    CONSTRAINT PK_auftrag PRIMARY KEY (auftrag_id),
    CONSTRAINT UQ_auftrag_auftragsnummer UNIQUE (auftragsnummer),
    CONSTRAINT FK_auftrag_kunde FOREIGN KEY (kunde_id)
        REFERENCES dbo.kunde (kunde_id),
    CONSTRAINT FK_auftrag_auftrag_status FOREIGN KEY (status_code)
        REFERENCES dbo.auftrag_status (status_code),
    CONSTRAINT CK_auftrag_beendet_nach_angelegt
        CHECK (beendet_am IS NULL OR beendet_am >= angelegt_am)
);