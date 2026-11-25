-- 07_Urun.sql : Urunler ve stok
-- Uzerinde INSTEAD OF DELETE trigger olacagi icin FK'lerde CASCADE yok.
CREATE TABLE dbo.Urun (
    UrunID        INT IDENTITY(1,1) NOT NULL,
    KategoriID    INT               NOT NULL,
    MarkaID       INT               NOT NULL,
    UrunAdi       NVARCHAR(100)     NOT NULL,
    Fiyat         DECIMAL(10,2)     NOT NULL,
    StokAdedi     INT               NOT NULL CONSTRAINT DF_Urun_StokAdedi    DEFAULT 0,
    GarantiSuresi SMALLINT          NOT NULL CONSTRAINT DF_Urun_Garanti      DEFAULT 24,
    EklenmeTarihi DATETIME2(0)      NOT NULL CONSTRAINT DF_Urun_EklenmeTarihi DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Urun          PRIMARY KEY (UrunID),
    CONSTRAINT FK_Urun_Kategori FOREIGN KEY (KategoriID) REFERENCES dbo.Kategori(KategoriID),
    CONSTRAINT FK_Urun_Marka    FOREIGN KEY (MarkaID)    REFERENCES dbo.Marka(MarkaID),
    CONSTRAINT CK_Urun_Fiyat     CHECK (Fiyat >= 0),
    CONSTRAINT CK_Urun_StokAdedi CHECK (StokAdedi >= 0),
    CONSTRAINT CK_Urun_Garanti   CHECK (GarantiSuresi >= 0)
);
GO
