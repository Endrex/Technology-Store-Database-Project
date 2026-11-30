-- procedure_testleri.sql : Asama 5 testleri (R1-R5). Sadece okur, veri degistirmez.
-- Beklenen sayilar 07_ornek_veri.sql'e gore. Once db_kur.py ile ornek veriyle kurun.
-- SSMS'te F5; ilk sonuc tablosunda Sonuc sutunu hepsi GECTI olmali.
USE TeknolojiMagazasi;
GO
SET NOCOUNT ON;

CREATE TABLE #sonuc (Test VARCHAR(10), Aciklama NVARCHAR(100), Beklenen INT, Gerceklesen INT);

CREATE TABLE #m (MusteriID INT, Ad NVARCHAR(50), Soyad NVARCHAR(50), Email VARCHAR(100), Il NVARCHAR(50),
                 Ilce NVARCHAR(50), Telefonlar NVARCHAR(4000), KayitTarihi DATETIME2(0));
CREATE TABLE #u (UrunID INT, UrunAdi NVARCHAR(100), Kategori NVARCHAR(50), Marka NVARCHAR(50),
                 Fiyat DECIMAL(10,2), StokAdedi INT, GarantiSuresi SMALLINT);
CREATE TABLE #s (SatisID INT, SatisTarihi DATETIME2(0), Musteri NVARCHAR(101), Satici NVARCHAR(100),
                 OdemeTipi NVARCHAR(20), UrunSayisi INT, ToplamTutar DECIMAL(12,2));

DECLARE @tel INT = (SELECT KategoriID FROM dbo.Kategori WHERE KategoriAdi = N'Telefon');
DECLARE @tab INT = (SELECT KategoriID FROM dbo.Kategori WHERE KategoriAdi = N'Tablet');
DECLARE @apl INT = (SELECT MarkaID FROM dbo.Marka WHERE MarkaAdi = N'Apple');
DECLARE @sam INT = (SELECT MarkaID FROM dbo.Marka WHERE MarkaAdi = N'Samsung');
DECLARE @bas DATE = DATEADD(DAY, -30, CAST(SYSDATETIME() AS DATE));
DECLARE @bit DATE = CAST(SYSDATETIME() AS DATE);

-- ---- R1 usp_MusteriAra (T10) ----
INSERT #m EXEC dbo.usp_MusteriAra;
INSERT #sonuc SELECT 'T10a', N'MusteriAra bos parametre: tum musteriler', 15, COUNT(*) FROM #m;
DELETE #m; INSERT #m EXEC dbo.usp_MusteriAra @Ad = N'Ay';
INSERT #sonuc SELECT 'T10b', N'MusteriAra @Ad=Ay (Ayse, Ayten)', 2, COUNT(*) FROM #m;
DELETE #m; INSERT #m EXEC dbo.usp_MusteriAra @Ad = N'Ay', @Soyad = N'Yıl';
INSERT #sonuc SELECT 'T10c', N'MusteriAra @Ad=Ay @Soyad=Yil (Ayse Yilmaz)', 1, COUNT(*) FROM #m;
DELETE #m; INSERT #m EXEC dbo.usp_MusteriAra @Ad = N'';
INSERT #sonuc SELECT 'T10d', N'MusteriAra @Ad bos metin = filtre yok', 15, COUNT(*) FROM #m;
DELETE #m; INSERT #m EXEC dbo.usp_MusteriAra @Ad = N'%';
INSERT #sonuc SELECT 'T10e', N'MusteriAra @Ad=% joker degil, duz karakter', 0, COUNT(*) FROM #m;
DELETE #m; INSERT #m EXEC dbo.usp_MusteriAra @Ad = N'Emre';
INSERT #sonuc SELECT 'T10f', N'MusteriAra telefonlar birlesik (Emre, 3 numara)', 1, COUNT(*) FROM #m WHERE Telefonlar LIKE '%,%';

-- ---- R2 usp_UrunAra ----
INSERT #u EXEC dbo.usp_UrunAra;
INSERT #sonuc SELECT 'R2a', N'UrunAra bos parametre: tum urunler', 20, COUNT(*) FROM #u;
DELETE #u; INSERT #u EXEC dbo.usp_UrunAra @UrunAdi = N'Galaxy';
INSERT #sonuc SELECT 'R2b', N'UrunAra @UrunAdi=Galaxy (S24, A55, Book4, Tab S9 FE, Buds2 Pro)', 5, COUNT(*) FROM #u;
DELETE #u; INSERT #u EXEC dbo.usp_UrunAra @KategoriID = @tel;
INSERT #sonuc SELECT 'R2c', N'UrunAra Telefon kategorisi', 6, COUNT(*) FROM #u;
DELETE #u; INSERT #u EXEC dbo.usp_UrunAra @MarkaID = @apl;
INSERT #sonuc SELECT 'R2d', N'UrunAra Apple markasi', 6, COUNT(*) FROM #u;
DELETE #u; INSERT #u EXEC dbo.usp_UrunAra @KategoriID = @tab, @MarkaID = @sam;
INSERT #sonuc SELECT 'R2e', N'UrunAra Tablet + Samsung', 1, COUNT(*) FROM #u;

-- ---- R3 usp_SatisRaporu ----
INSERT #s EXEC dbo.usp_SatisRaporu;
INSERT #sonuc SELECT 'R3a', N'SatisRaporu parametresiz: tum satislar', 12, COUNT(*) FROM #s;
DELETE #s; INSERT #s EXEC dbo.usp_SatisRaporu @BaslangicTarihi = @bas, @BitisTarihi = @bit;
INSERT #sonuc SELECT 'R3b', N'SatisRaporu son 30 gun', 7, COUNT(*) FROM #s;
DELETE #s; INSERT #s EXEC dbo.usp_SatisRaporu @MusteriAdi = N'Ayşe';
INSERT #sonuc SELECT 'R3c', N'SatisRaporu musteri=Ayse', 2, COUNT(*) FROM #s;
DELETE #s; INSERT #s EXEC dbo.usp_SatisRaporu @BitisTarihi = @bit;
INSERT #sonuc SELECT 'R3d', N'SatisRaporu bitis gunu dahil (bugune kadar hepsi)', 12, COUNT(*) FROM #s;
DELETE #s; INSERT #s EXEC dbo.usp_SatisRaporu;
INSERT #sonuc SELECT 'R3e', N'SatisRaporu ToplamTutar toplami = satir toplami', 1,
       IIF((SELECT SUM(ToplamTutar) FROM #s) = (SELECT SUM(Adet * BirimFiyat) FROM dbo.SatisDetay), 1, 0);
BEGIN TRY
    EXEC dbo.usp_SatisRaporu @BaslangicTarihi = @bit, @BitisTarihi = @bas;
    INSERT #sonuc VALUES ('R3f', N'SatisRaporu bitis < baslangic hata vermeli (50005)', 1, 0);
END TRY
BEGIN CATCH
    INSERT #sonuc VALUES ('R3f', N'SatisRaporu bitis < baslangic hata vermeli (50005)', 1, IIF(ERROR_NUMBER() = 50005, 1, 0));
END CATCH;

-- ---- R4 vw_KritikStok ----
INSERT #sonuc SELECT 'R4a', N'vw_KritikStok urun sayisi', 4, COUNT(*) FROM dbo.vw_KritikStok;
INSERT #sonuc SELECT 'R4b', N'vw_KritikStok hepsi <= 5', 0, COUNT(*) FROM dbo.vw_KritikStok WHERE StokAdedi > 5;

-- ---- R5 vw_KampanyaliUrunler ----
INSERT #sonuc SELECT 'R5a', N'vw_KampanyaliUrunler yalniz aktif kampanya (Sezon Indirimi, 4 urun)', 4, COUNT(*) FROM dbo.vw_KampanyaliUrunler;
INSERT #sonuc SELECT 'R5b', N'vw_KampanyaliUrunler bitmis/gelecek kampanya yok', 0, COUNT(*) FROM dbo.vw_KampanyaliUrunler
       WHERE KampanyaAdi <> N'Sezon İndirimi';
INSERT #sonuc SELECT 'R5c', N'IndirimliFiyat Galaxy S24 = 36549.15', 1, COUNT(*) FROM dbo.vw_KampanyaliUrunler
       WHERE UrunAdi = N'Galaxy S24' AND IndirimliFiyat = 36549.15;

SELECT Test, Aciklama, Beklenen, Gerceklesen,
       IIF(Beklenen = Gerceklesen, 'GECTI', 'KALDI') AS Sonuc
FROM #sonuc ORDER BY Test;

DROP TABLE #sonuc, #m, #u, #s;
GO

-- ---- 5 raporun ciktisi (rapordaki ekran goruntusu icin) ----
EXEC dbo.usp_MusteriAra @Ad = N'Ay';
EXEC dbo.usp_UrunAra @UrunAdi = N'Galaxy';
EXEC dbo.usp_SatisRaporu @BaslangicTarihi = '2000-01-01';
SELECT * FROM dbo.vw_KritikStok ORDER BY StokAdedi, UrunAdi;
SELECT * FROM dbo.vw_KampanyaliUrunler ORDER BY KampanyaAdi, UrunAdi;
GO