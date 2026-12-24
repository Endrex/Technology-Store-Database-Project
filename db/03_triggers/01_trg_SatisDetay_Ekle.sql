-- 01_trg_SatisDetay_Ekle.sql : FOR INSERT
-- Satisa urun eklenince: stok yetiyor mu bakar, stogu dusurur, satisin toplamini hesaplar.
-- Tek INSERT ile birden cok satir eklenebilir; bu yuzden adetler SUM ile toplanir.
CREATE TRIGGER dbo.trg_SatisDetay_Ekle
ON dbo.SatisDetay
FOR INSERT
AS
    SET NOCOUNT ON;

    -- 1) Stok, istenen adetten azsa islemi geri al
    IF EXISTS (SELECT * FROM dbo.Urun
               WHERE StokAdedi < (SELECT SUM(i.Adet) FROM inserted i WHERE i.UrunID = Urun.UrunID))
    BEGIN
        ROLLBACK;
        RAISERROR(N'Yetersiz stok.', 16, 1);
        RETURN;
    END

    -- 2) Stogu dusur
    UPDATE dbo.Urun
    SET StokAdedi = StokAdedi - (SELECT SUM(i.Adet) FROM inserted i WHERE i.UrunID = Urun.UrunID)
    WHERE UrunID IN (SELECT UrunID FROM inserted);

    -- 3) Satisin toplam tutarini satirlarindan hesapla
    UPDATE dbo.Satis
    SET ToplamTutar = (SELECT SUM(sd.Adet * sd.BirimFiyat) FROM dbo.SatisDetay sd WHERE sd.SatisID = Satis.SatisID)
    WHERE SatisID IN (SELECT SatisID FROM inserted);
GO
