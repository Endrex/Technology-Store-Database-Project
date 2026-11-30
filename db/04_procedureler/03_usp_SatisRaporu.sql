-- 03_usp_SatisRaporu.sql : R3 Satis raporu
-- Tarih bos birakilirsa o taraf sinirsiz. Bitis gunu de dahil (o gunun tum satislari gelir).
-- @MusteriAdi "Ad Soyad" icinde herhangi bir yerde aranir (orn. 'Ayse', 'Yilmaz', 'Ayse Yil').
-- Bitis tarihi baslangictan onceyse 50005 hatasi verir.
CREATE OR ALTER PROCEDURE dbo.usp_SatisRaporu
    @BaslangicTarihi DATE          = NULL,
    @BitisTarihi     DATE          = NULL,
    @MusteriAdi      NVARCHAR(101) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @BaslangicTarihi IS NOT NULL AND @BitisTarihi IS NOT NULL AND @BitisTarihi < @BaslangicTarihi
        THROW 50005, N'Bitiş tarihi başlangıç tarihinden önce olamaz.', 1;

    -- bosluklari kirp, bos metni NULL yap; % _ [ karakterlerini normal karaktere cevir
    DECLARE @MusteriKalip NVARCHAR(400) = NULLIF(LTRIM(RTRIM(@MusteriAdi)), N'');
    SET @MusteriKalip = REPLACE(REPLACE(REPLACE(@MusteriKalip, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');

    SELECT s.SatisID,
           s.SatisTarihi,
           m.Ad + N' ' + m.Soyad AS Musteri,
           k.AdSoyad             AS Satici,
           s.OdemeTipi,
           ISNULL(d.UrunSayisi, 0) AS UrunSayisi,   -- satistaki toplam urun adedi
           s.ToplamTutar
    FROM dbo.Satis s
    JOIN dbo.Musteri  m ON m.MusteriID   = s.MusteriID
    JOIN dbo.Kullanici k ON k.KullaniciID = s.KullaniciID
    OUTER APPLY (SELECT SUM(sd.Adet) AS UrunSayisi
                 FROM dbo.SatisDetay sd
                 WHERE sd.SatisID = s.SatisID) d
    WHERE (@BaslangicTarihi IS NULL OR s.SatisTarihi >= @BaslangicTarihi)
      -- saati at, sadece gunu karsilastir: bitis gunu 23:59'daki satis da dahil olur
      AND (@BitisTarihi     IS NULL OR CAST(s.SatisTarihi AS DATE) <= @BitisTarihi)
      AND (@MusteriKalip    IS NULL OR (m.Ad + N' ' + m.Soyad) LIKE N'%' + @MusteriKalip + N'%')
    ORDER BY s.SatisTarihi DESC, s.SatisID DESC
    OPTION (RECOMPILE);
END
GO
