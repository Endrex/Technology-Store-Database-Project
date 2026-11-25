CREATE TABLE dbo.Kategori (
    KategoriID   INT IDENTITY(1,1) NOT NULL,
    KategoriAdi  NVARCHAR(50)      NOT NULL,
    Aciklama     NVARCHAR(200)     NULL,
    CONSTRAINT PK_Kategori             PRIMARY KEY (KategoriID),
    CONSTRAINT UQ_Kategori_KategoriAdi UNIQUE (KategoriAdi)
);
GO