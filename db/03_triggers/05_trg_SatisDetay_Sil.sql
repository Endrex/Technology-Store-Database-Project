-- 05_trg_SatisDetay_Sil.sql : AFTER DELETE (tamamlayici)
-- Silinen satirin adedi stoga iade edilir, Satis.ToplamTutar azaltilir.
-- (Uygulama satis silmez; bu trigger SSMS'ten yapilan elle degisiklikleri tutarli tutar.)
CREATE OR ALTER TRIGGER dbo.trg_SatisDetay_Sil
ON dbo.SatisDetay
AFTER DELETE
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE u
    SET    u.StokAdedi = u.StokAdedi + d.ToplamAdet
    FROM   dbo.Urun u
    JOIN  (SELECT UrunID, SUM(Adet) AS ToplamAdet FROM deleted GROUP BY UrunID) d
           ON d.UrunID = u.UrunID;

    UPDATE s
    SET    s.ToplamTutar = s.ToplamTutar - t.Tutar
    FROM   dbo.Satis s
    JOIN  (SELECT SatisID, SUM(Adet * BirimFiyat) AS Tutar FROM deleted GROUP BY SatisID) t
           ON t.SatisID = s.SatisID;
END
GO