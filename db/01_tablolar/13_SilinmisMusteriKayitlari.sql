-- 13_SilinmisMusteriKayitlari.sql : Silinen musterilerin arsivi (K3). FK yok (kasitli); trg_Musteri_Sil doldurur.
CREATE TABLE dbo.SilinmisMusteriKayitlari (
    SilinenMusteriID INT IDENTITY(1,1) NOT NULL,
    MusteriID        INT               NOT NULL,   -- eski kimligin duz kopyasi
    Ad               NVARCHAR(50)      NOT NULL,
    Soyad            NVARCHAR(50)      NOT NULL,
    Telefonlar       VARCHAR(500)      NULL,       -- STRING_AGG ile birlesik
    Email            VARCHAR(100)      NULL,       -- UNIQUE yok (bilincli)
    Il               NVARCHAR(50)      NOT NULL,
    Ilce             NVARCHAR(50)      NOT NULL,
    KayitTarihi      DATETIME2(0)      NOT NULL,
    SilinmeTarihi    DATETIME2(0)      NOT NULL CONSTRAINT DF_SilinmisMusteri_SilinmeTarihi DEFAULT SYSDATETIME(),
    SilenKullanici   NVARCHAR(128)     NULL     CONSTRAINT DF_SilinmisMusteri_SilenKullanici DEFAULT SUSER_SNAME(),
    CONSTRAINT PK_SilinmisMusteriKayitlari PRIMARY KEY (SilinenMusteriID)
);
GO
