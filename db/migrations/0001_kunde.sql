CREATE TABLE dbo.kunde (
    kunde_id integer NOT NULL IDENTITY(1,1),
    name nvarchar(100) NOT NULL,
    strasse nvarchar(100),
    telefon nvarchar(30),
    email nvarchar(100),
    ort nvarchar(100),
    plz nvarchar(10),
    aktiv bit NOT NULL CONSTRAINT DF_kunde_aktiv DEFAULT (1),
    CONSTRAINT PK_kunde PRIMARY KEY (kunde_id)
);