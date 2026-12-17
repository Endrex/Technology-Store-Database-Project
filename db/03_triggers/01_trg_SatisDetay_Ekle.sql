-- 01_trg_SatisDetay_Ekle.sql : FOR INSERT (cekirdek trigger)
-- FOR ile AFTER SQL Server'da aynidir; odev "For ve Instead Of" dedigi icin burada FOR yazildi.
-- 1) Urun.StokAdedi eklenen adet kadar azalir; stok yetmiyorsa hic dusulmez
-- 2) Satis.ToplamTutar eklenen satirlarin Adet * BirimFiyat toplami kadar artar
-- Ayni satista ayni urun iki satir olamaz (PK), ama toplu eklemede farkli satislar ayni urunu
-- icerebilir; bu yuzden adetler UrunID bazinda toplanir.
-- Stok kontrolu ve dusme tek UPDATE'te yapilir (WHERE StokAdedi >= ToplamAdet). UPDATE satiri
-- kilitledigi icin ayni anda gelen ikinci satis birincinin bitmesini bekler ve guncel stogu gorur.
-- Yetersiz stokta transaction geri alinir ve THROW 50001 firlatilir.
CREATE OR ALTER TRIGGER dbo.trg_SatisDetay_Ekle
ON dbo.SatisDetay
FOR INSERT
AS
BEGIN
    SET NOCOUNT ON;

    IF NOT EXISTS (SELECT 1 FROM inserted) RETURN;

    DECLARE @Istenen TABLE (UrunID INT PRIMARY KEY, ToplamAdet INT NOT NULL);
    DECLARE @UrunSayisi INT, @DusulenUrunSayisi INT;

    INSERT INTO @Istenen (UrunID, ToplamAdet)
    SELECT UrunID, SUM(Adet)
    FROM inserted
    GROUP BY UrunID;

    SET @UrunSayisi = @@ROWCOUNT;

    UPDATE u
    SET    u.StokAdedi = u.StokAdedi - i.ToplamAdet
    FROM   dbo.Urun u
    JOIN   @Istenen i ON i.UrunID = u.UrunID
    WHERE  u.StokAdedi >= i.ToplamAdet;

    SET @DusulenUrunSayisi = @@ROWCOUNT;

    -- Stogu yetmeyen urun varsa onun satiri guncellenmemistir
    IF @DusulenUrunSayisi < @UrunSayisi
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50001, N'Yetersiz stok.', 1;
    END;

    UPDATE s
    SET    s.ToplamTutar = s.ToplamTutar + t.Tutar
    FROM   dbo.Satis s
    JOIN  (SELECT SatisID, SUM(Adet * BirimFiyat) AS Tutar FROM inserted GROUP BY SatisID) t
           ON t.SatisID = s.SatisID;
END
GO
