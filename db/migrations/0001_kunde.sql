CREATE TABLE dbo.kunde (
    kunde_id int NOT NULL IDENTITY(1,1),
    name nvarchar(100) NOT NULL,
    strasse nvarchar(100) NULL,
    telefon nvarchar(30) NULL,
    email nvarchar(100) NULL,
    ort nvarchar(100) NULL,
    plz nvarchar(10) NULL,
    aktiv bit NOT NULL CONSTRAINT DF_kunde_aktiv DEFAULT (1),
    CONSTRAINT PK_kunde PRIMARY KEY (kunde_id)
);