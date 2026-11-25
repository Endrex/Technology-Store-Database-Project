-- 04_Kullanici.sql : Uygulamaya giris yapan kullanicilar
CREATE TABLE dbo.Kullanici (
    KullaniciID     INT IDENTITY(1,1) NOT NULL,
    RolID           INT               NOT NULL,
    KullaniciAdi    NVARCHAR(50)      NOT NULL,
    SifreHash       VARCHAR(100)      NOT NULL,   -- bcrypt hash (60 karakter)
    AdSoyad         NVARCHAR(100)     NOT NULL,
    Aktif           BIT               NOT NULL CONSTRAINT DF_Kullanici_Aktif DEFAULT 1,
    OlusturmaTarihi DATETIME2(0)      NOT NULL CONSTRAINT DF_Kullanici_OlusturmaTarihi DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Kullanici              PRIMARY KEY (KullaniciID),
    CONSTRAINT FK_Kullanici_Rol          FOREIGN KEY (RolID) REFERENCES dbo.Rol(RolID),
    CONSTRAINT UQ_Kullanici_KullaniciAdi UNIQUE (KullaniciAdi)
);
GO
