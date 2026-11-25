-- 08_Kampanya.sql : Indirim kampanyalari
CREATE TABLE dbo.Kampanya (
    KampanyaID      INT IDENTITY(1,1) NOT NULL,
    KampanyaAdi     NVARCHAR(100)     NOT NULL,
    IndirimOrani    DECIMAL(5,2)      NOT NULL,   -- yuzde
    BaslangicTarihi DATE              NOT NULL,
    BitisTarihi     DATE              NOT NULL,
    CONSTRAINT PK_Kampanya              PRIMARY KEY (KampanyaID),
    CONSTRAINT CK_Kampanya_IndirimOrani CHECK (IndirimOrani >= 0 AND IndirimOrani <= 100),
    CONSTRAINT CK_Kampanya_Tarih        CHECK (BitisTarihi >= BaslangicTarihi)
);
GO
