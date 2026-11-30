-- 05_Musteri.sql : Musteriler (telefon ayri tabloda, K17)
-- Email icin tekillik, NULL'lara izin veren filtreli UNIQUE index ile saglanir
CREATE TABLE dbo.Musteri (
    MusteriID   INT IDENTITY(1,1) NOT NULL,
    Ad          NVARCHAR(50)      NOT NULL,
    Soyad       NVARCHAR(50)      NOT NULL,
    Email       VARCHAR(100)      NULL,
    Il          NVARCHAR(50)      NOT NULL,
    Ilce        NVARCHAR(50)      NOT NULL,
    KayitTarihi DATETIME2(0)      NOT NULL CONSTRAINT DF_Musteri_KayitTarihi DEFAULT SYSDATETIME(),
    CONSTRAINT PK_Musteri       PRIMARY KEY (MusteriID),
    CONSTRAINT CK_Musteri_Email CHECK (Email LIKE '%@%')
);
GO
