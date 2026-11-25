-- 12_SilinmisUrunKayitlari.sql : Silinen urunlerin arsivi (K3). FK yok (kasitli); trg_Urun_Sil doldurur.
CREATE TABLE dbo.SilinmisUrunKayitlari (
    SilinenUrunID INT IDENTITY(1,1) NOT NULL,
    UrunID        INT               NOT NULL,   -- eski kimligin duz kopyasi
    KategoriID    INT               NOT NULL,
    MarkaID       INT               NOT NULL,
    UrunAdi       NVARCHAR(100)     NOT NULL,
    Fiyat         DECIMAL(10,2)     NOT NULL,
    StokAdedi     INT               NOT NULL,
    GarantiSuresi SMALLINT          NOT NULL,
    EklenmeTarihi DATETIME2(0)      NOT NULL,
    SilinmeTarihi DATETIME2(0)      NOT NULL CONSTRAINT DF_SilinmisUrun_SilinmeTarihi DEFAULT SYSDATETIME(),
    SilenKullanici NVARCHAR(128)    NULL     CONSTRAINT DF_SilinmisUrun_SilenKullanici DEFAULT SUSER_SNAME(),
    CONSTRAINT PK_SilinmisUrunKayitlari PRIMARY KEY (SilinenUrunID)
);
GO
