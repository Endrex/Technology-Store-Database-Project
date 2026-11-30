-- 03_usp_SatisRaporu.sql : R3 Satis raporu (Dokuman 8)
-- Tarihler DATE; bos (NULL) ise o uc acik demektir. Bitis tarihi DAHILDIR (gunun sonuna kadar).
-- @MusteriAdi: musterinin "Ad Soyad" metni icinde GECEN ifade (orn. 'Ayse', 'Yilmaz', 'Ayse Yil').
-- UrunSayisi: satistaki toplam urun adedi (SatisDetay.Adet toplami).
-- Hata: Bitis < Baslangic ise THROW 50005 (backend 422'ye cevirir).
CREATE OR ALTER PROCEDURE dbo.usp_SatisRaporu
    @BaslangicTarihi DATE          = NULL,
    @BitisTarihi     DATE          = NULL,
    @MusteriAdi      NVARCHAR(101) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @BaslangicTarihi IS NOT NULL AND @BitisTarihi IS NOT NULL AND @BitisTarihi < @BaslangicTarihi
        THROW 50005, N'Bitiş tarihi başlangıç tarihinden önce olamaz.', 1;

    DECLARE @MusteriKalip NVARCHAR(400) = NULLIF(LTRIM(RTRIM(@MusteriAdi)), N'');
    SET @MusteriKalip = REPLACE(REPLACE(REPLACE(@MusteriKalip, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');

    SELECT s.SatisID,
           s.SatisTarihi,
           m.Ad + N' ' + m.Soyad AS Musteri,
           k.AdSoyad             AS Satici,
           s.OdemeTipi,
           ISNULL(d.UrunSayisi, 0) AS UrunSayisi,
           s.ToplamTutar
    FROM dbo.Satis s
    JOIN dbo.Musteri  m ON m.MusteriID   = s.MusteriID
    JOIN dbo.Kullanici k ON k.KullaniciID = s.KullaniciID
    OUTER APPLY (SELECT SUM(sd.Adet) AS UrunSayisi
                 FROM dbo.SatisDetay sd
                 WHERE sd.SatisID = s.SatisID) d
    WHERE (@BaslangicTarihi IS NULL OR s.SatisTarihi >= @BaslangicTarihi)
      AND (@BitisTarihi     IS NULL OR s.SatisTarihi <  DATEADD(DAY, 1, CAST(@BitisTarihi AS DATETIME2(0))))
      AND (@MusteriKalip    IS NULL OR (m.Ad + N' ' + m.Soyad) LIKE N'%' + @MusteriKalip + N'%')
    ORDER BY s.SatisTarihi DESC, s.SatisID DESC
    OPTION (RECOMPILE);
END
GO