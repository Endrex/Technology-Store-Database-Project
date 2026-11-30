-- 04_trg_SatisDetay_Guncelle.sql : AFTER UPDATE (tamamlayici)
-- Adet/BirimFiyat degisirse fark stoga ve Satis.ToplamTutar'a yansitilir.
-- Satir anahtari (SatisID, UrunID) degistirilemez (50004). Kontrol bilerek UPDATE(sutun) ile yapilir:
-- sutun SET'te gecerse ayni degeri yazsa bile reddedilir. Degerleri karsilastirmak (inserted EXCEPT deleted)
-- iki satirin anahtarlarini takas eden bir UPDATE'i yakalayamaz; o durumda stok yanlis urune yazilirdi.
CREATE OR ALTER TRIGGER dbo.trg_SatisDetay_Guncelle
ON dbo.SatisDetay
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF UPDATE(SatisID) OR UPDATE(UrunID)
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50004, N'Satış satırının satış ve ürün bilgisi değiştirilemez.', 1;
    END;

    IF NOT (UPDATE(Adet) OR UPDATE(BirimFiyat)) RETURN;

    DECLARE @StokFarki TABLE (UrunID INT PRIMARY KEY, Fark INT NOT NULL);
    DECLARE @TutarFarki TABLE (SatisID INT PRIMARY KEY, Fark DECIMAL(12,2) NOT NULL);

    INSERT INTO @StokFarki (UrunID, Fark)
    SELECT i.UrunID, SUM(i.Adet - d.Adet)
    FROM inserted i
    JOIN deleted d ON d.SatisID = i.SatisID AND d.UrunID = i.UrunID
    GROUP BY i.UrunID;

    INSERT INTO @TutarFarki (SatisID, Fark)
    SELECT i.SatisID, SUM(i.Adet * i.BirimFiyat - d.Adet * d.BirimFiyat)
    FROM inserted i
    JOIN deleted d ON d.SatisID = i.SatisID AND d.UrunID = i.UrunID
    GROUP BY i.SatisID;

    -- Stok kontrolu ve degisiklik tek UPDATE'te (eszamanli satista yaris olmasin, bkz. trg_SatisDetay_Ekle).
    -- Adet azaliyorsa Fark negatiftir, kosul her zaman saglanir ve stok geri artar.
    DECLARE @UrunSayisi INT, @GuncellenenUrunSayisi INT;
    SELECT @UrunSayisi = COUNT(*) FROM @StokFarki;

    UPDATE u
    SET    u.StokAdedi = u.StokAdedi - f.Fark
    FROM   dbo.Urun u
    JOIN   @StokFarki f ON f.UrunID = u.UrunID
    WHERE  u.StokAdedi >= f.Fark;

    SET @GuncellenenUrunSayisi = @@ROWCOUNT;

    IF @GuncellenenUrunSayisi < @UrunSayisi
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50001, N'Yetersiz stok.', 1;
    END;

    UPDATE s
    SET    s.ToplamTutar = s.ToplamTutar + t.Fark
    FROM   dbo.Satis s
    JOIN   @TutarFarki t ON t.SatisID = s.SatisID;
END
GO