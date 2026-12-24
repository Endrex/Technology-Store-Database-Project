-- 05_trg_SatisDetay_Sil.sql : AFTER DELETE
-- Satistan satir silinince adedi stoga geri ekler, satisin toplamini yeniden hesaplar.
-- (Uygulama satis silmez; bu trigger SSMS'ten yapilan silmelerde stogu dogru tutar.)
CREATE TRIGGER dbo.trg_SatisDetay_Sil
ON dbo.SatisDetay
AFTER DELETE
AS
    SET NOCOUNT ON;

    UPDATE dbo.Urun
    SET StokAdedi = StokAdedi + (SELECT SUM(d.Adet) FROM deleted d WHERE d.UrunID = Urun.UrunID)
    WHERE UrunID IN (SELECT UrunID FROM deleted);

    -- ISNULL: satista hic satir kalmadiysa SUM NULL doner, toplam 0 olmali
    UPDATE dbo.Satis
    SET ToplamTutar = ISNULL((SELECT SUM(sd.Adet * sd.BirimFiyat) FROM dbo.SatisDetay sd WHERE sd.SatisID = Satis.SatisID), 0)
    WHERE SatisID IN (SELECT SatisID FROM deleted);
GO
