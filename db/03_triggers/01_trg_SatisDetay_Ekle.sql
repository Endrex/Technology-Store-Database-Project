-- 01_trg_SatisDetay_Ekle.sql : AFTER INSERT (cekirdek trigger)
-- 1) Stok yeterli mi? (ayni urunden birden cok satir olabilir -> Adet toplami alinir)
-- 2) Urun.StokAdedi eklenen adet kadar azalir
-- 3) Satis.ToplamTutar eklenen satirlarin Adet * BirimFiyat toplami kadar artar
-- Yetersiz stokta transaction geri alinir ve THROW 50001 firlatilir.
CREATE OR ALTER TRIGGER dbo.trg_SatisDetay_Ekle
ON dbo.SatisDetay
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM (SELECT UrunID, SUM(Adet) AS ToplamAdet FROM inserted GROUP BY UrunID) i
        JOIN dbo.Urun u ON u.UrunID = i.UrunID
        WHERE u.StokAdedi < i.ToplamAdet
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50001, N'Yetersiz stok.', 1;
    END;

    UPDATE u
    SET    u.StokAdedi = u.StokAdedi - i.ToplamAdet
    FROM   dbo.Urun u
    JOIN  (SELECT UrunID, SUM(Adet) AS ToplamAdet FROM inserted GROUP BY UrunID) i
           ON i.UrunID = u.UrunID;

    UPDATE s
    SET    s.ToplamTutar = s.ToplamTutar + t.Tutar
    FROM   dbo.Satis s
    JOIN  (SELECT SatisID, SUM(Adet * BirimFiyat) AS Tutar FROM inserted GROUP BY SatisID) t
           ON t.SatisID = s.SatisID;
END
GO