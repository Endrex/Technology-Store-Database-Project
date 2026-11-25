-- 10_SatisDetay.sql : Satis - Urun N:M ara tablosu (ER'deki Icerir)
-- BirimFiyat satis anindaki fiyatin kopyasidir; Urun.Fiyat degisse de gecmis satis degismez.
CREATE TABLE dbo.SatisDetay (
    SatisID    INT           NOT NULL,
    UrunID     INT           NOT NULL,
    Adet       INT           NOT NULL,
    BirimFiyat DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_SatisDetay        PRIMARY KEY (SatisID, UrunID),
    CONSTRAINT FK_SatisDetay_Satis  FOREIGN KEY (SatisID) REFERENCES dbo.Satis(SatisID),
    CONSTRAINT FK_SatisDetay_Urun   FOREIGN KEY (UrunID)  REFERENCES dbo.Urun(UrunID),
    CONSTRAINT CK_SatisDetay_Adet       CHECK (Adet > 0),
    CONSTRAINT CK_SatisDetay_BirimFiyat CHECK (BirimFiyat >= 0)
);
GO
