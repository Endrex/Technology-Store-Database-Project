-- 02_trg_Urun_Sil.sql : INSTEAD OF DELETE (cekirdek trigger)
-- Satisi olan urun silinemez (50003). Digerleri arsive kopyalanir, UrunKampanya baglantilari
-- temizlenir ve son olarak urunler Urun tablosundan silinir (INSTEAD OF oldugu icin silmeyi biz yapariz).
-- SilenKullanici: backend SESSION_CONTEXT(N'KullaniciAdi') ayarladiysa o, yoksa SUSER_SNAME() (K21).
CREATE OR ALTER TRIGGER dbo.trg_Urun_Sil
ON dbo.Urun
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.SatisDetay sd JOIN deleted d ON d.UrunID = sd.UrunID)
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50003, N'Satışı olan ürün silinemez.', 1;
    END;

    INSERT INTO dbo.SilinmisUrunKayitlari
        (UrunID, KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi, GarantiSuresi, EklenmeTarihi, SilenKullanici)
    SELECT d.UrunID, d.KategoriID, d.MarkaID, d.UrunAdi, d.Fiyat, d.StokAdedi, d.GarantiSuresi, d.EklenmeTarihi,
           COALESCE(CONVERT(NVARCHAR(128), SESSION_CONTEXT(N'KullaniciAdi')), SUSER_SNAME())
    FROM deleted d;

    DELETE uk
    FROM dbo.UrunKampanya uk
    JOIN deleted d ON d.UrunID = uk.UrunID;

    DELETE u
    FROM dbo.Urun u
    JOIN deleted d ON d.UrunID = u.UrunID;
END
GO