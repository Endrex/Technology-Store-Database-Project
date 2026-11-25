-- 11_UrunKampanya.sql : Urun - Kampanya N:M ara tablosu (ER'deki DahilEdilir)
-- Urun silinirken baglantilari trg_Urun_Sil temizler (CASCADE kullanilamaz).
CREATE TABLE dbo.UrunKampanya (
    UrunID     INT NOT NULL,
    KampanyaID INT NOT NULL,
    CONSTRAINT PK_UrunKampanya          PRIMARY KEY (UrunID, KampanyaID),
    CONSTRAINT FK_UrunKampanya_Urun     FOREIGN KEY (UrunID)     REFERENCES dbo.Urun(UrunID),
    CONSTRAINT FK_UrunKampanya_Kampanya FOREIGN KEY (KampanyaID) REFERENCES dbo.Kampanya(KampanyaID)
);
GO
