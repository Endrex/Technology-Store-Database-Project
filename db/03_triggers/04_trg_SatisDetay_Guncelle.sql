-- 04_trg_SatisDetay_Guncelle.sql : AFTER UPDATE (tamamlayici)
-- Adet/BirimFiyat degisirse fark stoga ve Satis.ToplamTutar'a yansitilir.
-- Satir anahtari (SatisID, UrunID) degistirilemez (50004).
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

    -- Adet artiyorsa stok yetmeli
    IF EXISTS (
        SELECT 1 FROM @StokFarki f
        JOIN dbo.Urun u ON u.UrunID = f.UrunID
        WHERE f.Fark > u.StokAdedi
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50001, N'Yetersiz stok.', 1;
    END;

    UPDATE u
    SET    u.StokAdedi = u.StokAdedi - f.Fark
    FROM   dbo.Urun u
    JOIN   @StokFarki f ON f.UrunID = u.UrunID;

    UPDATE s
    SET    s.ToplamTutar = s.ToplamTutar + t.Fark
    FROM   dbo.Satis s
    JOIN   @TutarFarki t ON t.SatisID = s.SatisID;
END
GO