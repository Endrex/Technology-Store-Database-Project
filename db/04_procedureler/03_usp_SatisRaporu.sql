-- 03_usp_SatisRaporu.sql : R3 Satis raporu (tarih araligina ve musteri adina gore)
-- Bos birakilan parametre filtrelenmez. Baslangic ve bitis gunleri rapora dahildir.
-- Ornek: EXEC usp_SatisRaporu '2026-12-01', '2026-12-31', 'Ayse'
CREATE PROCEDURE dbo.usp_SatisRaporu
    @BaslangicTarihi DATE          = NULL,
    @BitisTarihi     DATE          = NULL,
    @MusteriAdi      NVARCHAR(101) = NULL
AS
    SET NOCOUNT ON;

    IF (@BitisTarihi < @BaslangicTarihi)
    BEGIN
        RAISERROR(N'Bitiş tarihi başlangıç tarihinden önce olamaz.', 16, 1);
        RETURN;
    END

    -- CAST(... AS DATE): saati atar, sadece gunler karsilastirilir
    SELECT s.SatisID,
           s.SatisTarihi,
           m.Ad + ' ' + m.Soyad AS Musteri,
           k.AdSoyad            AS Satici,
           s.OdemeTipi,
           ISNULL((SELECT SUM(sd.Adet) FROM dbo.SatisDetay sd WHERE sd.SatisID = s.SatisID), 0) AS UrunSayisi,
           s.ToplamTutar
    FROM dbo.Satis s
    INNER JOIN dbo.Musteri   m ON m.MusteriID   = s.MusteriID
    INNER JOIN dbo.Kullanici k ON k.KullaniciID = s.KullaniciID
    WHERE CAST(s.SatisTarihi AS DATE) >= ISNULL(@BaslangicTarihi, s.SatisTarihi)
      AND CAST(s.SatisTarihi AS DATE) <= ISNULL(@BitisTarihi, s.SatisTarihi)
      AND m.Ad + ' ' + m.Soyad LIKE '%' + ISNULL(@MusteriAdi, '') + '%'
    ORDER BY s.SatisTarihi DESC, s.SatisID DESC;
GO
