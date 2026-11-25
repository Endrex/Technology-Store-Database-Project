CREATE TABLE dbo.Marka (
    MarkaID   INT IDENTITY(1,1) NOT NULL,
    MarkaAdi  NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_Marka          PRIMARY KEY (MarkaID),
    CONSTRAINT UQ_Marka_MarkaAdi UNIQUE (MarkaAdi)
);
GO