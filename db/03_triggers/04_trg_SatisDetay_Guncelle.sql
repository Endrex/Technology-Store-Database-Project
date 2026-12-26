-- 04_trg_SatisDetay_Guncelle.sql : AFTER UPDATE
-- Satis satirinin adedi ya da fiyati degisince stogu ve satisin toplamini duzeltir.
-- Uygulamada: Satislar > Detay > Adet Degistir.
-- deleted: eski degerler, inserted: yeni degerler. Yeni stok = stok + eski adet - yeni adet
CREATE TRIGGER dbo.trg_SatisDetay_Guncelle
ON dbo.SatisDetay
AFTER UPDATE
AS
    SET NOCOUNT ON;

    -- 1) Satirin satisi ya da urunu degistirilemez: yeni satirin eskisi bulunamiyorsa anahtar degismistir
    IF EXISTS (SELECT * FROM inserted i
               LEFT JOIN deleted d ON d.SatisID = i.SatisID AND d.UrunID = i.UrunID
               WHERE d.UrunID IS NULL)
    BEGIN
        ROLLBACK;
        RAISERROR(N'Satış satırının satış ve ürün bilgisi değiştirilemez.', 16, 1);
        RETURN;
    END

    -- 2) Adet artisina stok yetmiyorsa islemi geri al
    IF EXISTS (SELECT * FROM dbo.Urun
               WHERE StokAdedi + (SELECT SUM(d.Adet) FROM deleted  d WHERE d.UrunID = Urun.UrunID)
                               < (SELECT SUM(i.Adet) FROM inserted i WHERE i.UrunID = Urun.UrunID))
    BEGIN
        ROLLBACK;
        RAISERROR(N'Yetersiz stok.', 16, 1);
        RETURN;
    END

    -- 3) Eski adedi geri ekle, yeni adedi dus
    UPDATE dbo.Urun
    SET StokAdedi = StokAdedi + (SELECT SUM(d.Adet) FROM deleted  d WHERE d.UrunID = Urun.UrunID)
                              - (SELECT SUM(i.Adet) FROM inserted i WHERE i.UrunID = Urun.UrunID)
    WHERE UrunID IN (SELECT UrunID FROM inserted);

    -- 4) Satisin toplam tutarini yeniden hesapla
    UPDATE dbo.Satis
    SET ToplamTutar = (SELECT SUM(sd.Adet * sd.BirimFiyat) FROM dbo.SatisDetay sd WHERE sd.SatisID = Satis.SatisID)
    WHERE SatisID IN (SELECT SatisID FROM inserted);
GO
