-- 02_trg_Urun_Sil.sql : INSTEAD OF DELETE
-- Satisi olan urun silinemez. Digerleri once SilinmisUrunKayitlari tablosuna yazilir, sonra silinir.
-- INSTEAD OF, DELETE'in yerine calisir; bu yuzden gercek silmeyi de trigger yapar.
CREATE TRIGGER dbo.trg_Urun_Sil
ON dbo.Urun
INSTEAD OF DELETE
AS
    SET NOCOUNT ON;

    IF EXISTS (SELECT * FROM dbo.SatisDetay WHERE UrunID IN (SELECT UrunID FROM deleted))
    BEGIN
        ROLLBACK;
        RAISERROR(N'Satışı olan ürün silinemez.', 16, 1);
        RETURN;
    END

    -- 1) Silinenleri arsive yaz (SilinmeTarihi ve SilenKullanici DEFAULT ile dolar)
    INSERT INTO dbo.SilinmisUrunKayitlari
        (UrunID, KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi, GarantiSuresi, EklenmeTarihi)
    SELECT UrunID, KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi, GarantiSuresi, EklenmeTarihi
    FROM deleted;

    -- 2) Once kampanya baglantilarini, sonra urunu sil (FK hatasi olmasin)
    DELETE FROM dbo.UrunKampanya WHERE UrunID IN (SELECT UrunID FROM deleted);
    DELETE FROM dbo.Urun         WHERE UrunID IN (SELECT UrunID FROM deleted);
GO
