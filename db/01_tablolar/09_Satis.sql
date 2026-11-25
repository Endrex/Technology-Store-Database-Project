-- 09_Satis.sql : Satis basligi. ToplamTutar'i trigger gunceller (K7).
CREATE TABLE dbo.Satis (
    SatisID     INT IDENTITY(1,1) NOT NULL,
    MusteriID   INT               NOT NULL,
    KullaniciID INT               NOT NULL,
    SatisTarihi DATETIME2(0)      NOT NULL CONSTRAINT DF_Satis_SatisTarihi DEFAULT SYSDATETIME(),
    OdemeTipi   NVARCHAR(20)      NOT NULL,
    ToplamTutar DECIMAL(12,2)     NOT NULL CONSTRAINT DF_Satis_ToplamTutar DEFAULT 0,
    CONSTRAINT PK_Satis             PRIMARY KEY (SatisID),
    CONSTRAINT FK_Satis_Musteri     FOREIGN KEY (MusteriID)   REFERENCES dbo.Musteri(MusteriID),
    CONSTRAINT FK_Satis_Kullanici   FOREIGN KEY (KullaniciID) REFERENCES dbo.Kullanici(KullaniciID),
    CONSTRAINT CK_Satis_OdemeTipi   CHECK (OdemeTipi IN (N'Nakit', N'KrediKarti', N'Havale')),
    CONSTRAINT CK_Satis_ToplamTutar CHECK (ToplamTutar >= 0)
);
GO
