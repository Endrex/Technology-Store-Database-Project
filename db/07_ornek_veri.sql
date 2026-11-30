-- 07_ornek_veri.sql : Demo ve test icin ornek veri (Dokuman 13.4)
-- Tarihler bugune gore yazildi (DATEADD), yani "aktif kampanya" ve "son 30 gun" hep dogru kalir.
-- Stoklar satistan ONCEKI hali; satislar SatisDetay'a eklenince trigger stogu dusurur
-- ve Satis.ToplamTutar'i hesaplar.
-- Hata olursa hicbir sey yazilmasin diye hepsi tek transaction icinde.

SET XACT_ABORT ON;
SET QUOTED_IDENTIFIER ON;   -- Musteri'deki filtreli index icin gerekli
SET NOCOUNT ON;

BEGIN TRAN;

DECLARE @gun   DATE         = CAST(SYSDATETIME() AS DATE);   -- kampanyalar icin
DECLARE @bugun DATETIME2(0) = CAST(@gun AS DATETIME2(0));    -- satislar icin (bugun 00:00)

-- ---------- Satici kayitlari ----------
-- Bunlar giris yapacak kullanicilar degil, satislarin "satici" sutunu icin.
-- SifreHash '-' gecerli bir bcrypt hash'i olmadigi icin bu hesaplarla giris yapilamaz;
-- ayrica pasif (Aktif = 0). Gercek kullanicilar sonradan eklenecek.
DECLARE @calisan INT = (SELECT RolID FROM dbo.Rol WHERE RolAdi = N'Calisan');

INSERT INTO dbo.Kullanici (RolID, KullaniciAdi, SifreHash, AdSoyad, Aktif)
VALUES (@calisan, N'ahmet.demir',  '-', N'Ahmet Demir',  0),
       (@calisan, N'merve.yalcin', '-', N'Merve Yalçın', 0);

DECLARE @ahmet INT = (SELECT KullaniciID FROM dbo.Kullanici WHERE KullaniciAdi = N'ahmet.demir');
DECLARE @merve INT = (SELECT KullaniciID FROM dbo.Kullanici WHERE KullaniciAdi = N'merve.yalcin');

-- ---------- Kategori (5) ve Marka (6) ----------
INSERT INTO dbo.Kategori (KategoriAdi, Aciklama)
VALUES (N'Telefon',             N'Akıllı telefonlar'),
       (N'Dizüstü Bilgisayar',  N'Laptop ve notebook'),
       (N'Tablet',              NULL),
       (N'Aksesuar',            N'Mouse, klavye, şarj aleti vb.'),
       (N'Kulaklık',            NULL);

INSERT INTO dbo.Marka (MarkaAdi)
VALUES (N'Apple'), (N'Samsung'), (N'Xiaomi'), (N'Lenovo'), (N'Logitech'), (N'Sony');

-- ---------- Urun (20) ----------
-- Satislardan sonra stogu 5 ve alti kalacaklar (kritik stok): iPhone 15 Pro (3), MacBook Air M3 (2),
-- Lenovo Tab P12 (4), WH-1000XM5 (0)
INSERT INTO dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi, GarantiSuresi)
SELECT k.KategoriID, m.MarkaID, v.UrunAdi, v.Fiyat, v.Stok, v.Garanti
FROM (VALUES
    (N'Telefon',            N'Apple',    N'iPhone 15',               52999.00, 13, 24),
    (N'Telefon',            N'Apple',    N'iPhone 15 Pro',           67999.00,  4, 24),
    (N'Telefon',            N'Samsung',  N'Galaxy S24',              42999.00, 17, 24),
    (N'Telefon',            N'Samsung',  N'Galaxy A55',              18999.00, 21, 24),
    (N'Telefon',            N'Xiaomi',   N'Redmi Note 13',           11999.00, 27, 24),
    (N'Telefon',            N'Xiaomi',   N'Xiaomi 14',               34999.00, 10, 24),
    (N'Dizüstü Bilgisayar', N'Apple',    N'MacBook Air M3',          54999.00,  5, 24),
    (N'Dizüstü Bilgisayar', N'Lenovo',   N'IdeaPad Slim 5',          32999.00,  9, 24),
    (N'Dizüstü Bilgisayar', N'Lenovo',   N'ThinkPad E14',            38999.00,  8, 36),
    (N'Dizüstü Bilgisayar', N'Samsung',  N'Galaxy Book4',            36999.00,  7, 24),
    (N'Tablet',             N'Apple',    N'iPad 10. Nesil',          17999.00, 13, 24),
    (N'Tablet',             N'Samsung',  N'Galaxy Tab S9 FE',        15999.00,  9, 24),
    (N'Tablet',             N'Lenovo',   N'Lenovo Tab P12',          12999.00,  4, 24),
    (N'Tablet',             N'Xiaomi',   N'Xiaomi Pad 6',            11499.00, 11, 24),
    (N'Aksesuar',           N'Logitech', N'MX Master 3S Mouse',       3999.00, 32, 24),
    (N'Aksesuar',           N'Logitech', N'MX Keys Klavye',           4499.00, 27, 24),
    (N'Aksesuar',           N'Apple',    N'Apple 20W Şarj Adaptörü',   899.00, 43, 12),
    (N'Kulaklık',           N'Apple',    N'AirPods Pro 2',            8999.00, 21, 24),
    (N'Kulaklık',           N'Sony',     N'WH-1000XM5',              12999.00,  2, 24),
    (N'Kulaklık',           N'Samsung',  N'Galaxy Buds2 Pro',         5499.00, 15, 24)
) v (Kategori, Marka, UrunAdi, Fiyat, Stok, Garanti)
JOIN dbo.Kategori k ON k.KategoriAdi = v.Kategori
JOIN dbo.Marka    m ON m.MarkaAdi    = v.Marka;

-- ---------- Musteri (15) ve MusteriTelefon (20) ----------
-- 4 musterinin e-postasi yok; Ayse, Elif ve Hakan'in 2, Emre'nin 3 telefonu var.
INSERT INTO dbo.Musteri (Ad, Soyad, Email, Il, Ilce, KayitTarihi)
VALUES (N'Ayşe',   N'Yılmaz', 'ayse.yilmaz@mail.com',  N'İstanbul',  N'Kadıköy',     DATEADD(DAY, -120, @bugun)),
       (N'Mehmet', N'Kaya',   'mehmet.kaya@mail.com',  N'Ankara',    N'Çankaya',     DATEADD(DAY, -110, @bugun)),
       (N'Can',    N'Öztürk', NULL,                    N'İzmir',     N'Karşıyaka',   DATEADD(DAY, -100, @bugun)),
       (N'Elif',   N'Şahin',  'elif.sahin@mail.com',   N'İstanbul',  N'Beşiktaş',    DATEADD(DAY,  -95, @bugun)),
       (N'Burak',  N'Çelik',  'burak.celik@mail.com',  N'Bursa',     N'Nilüfer',     DATEADD(DAY,  -90, @bugun)),
       (N'Ayten',  N'Arslan', NULL,                    N'Ankara',    N'Keçiören',    DATEADD(DAY,  -80, @bugun)),
       (N'Emre',   N'Doğan',  'emre.dogan@mail.com',   N'Antalya',   N'Muratpaşa',   DATEADD(DAY,  -70, @bugun)),
       (N'Selin',  N'Aydın',  'selin.aydin@mail.com',  N'İzmir',     N'Bornova',     DATEADD(DAY,  -60, @bugun)),
       (N'Murat',  N'Yıldız', NULL,                    N'Konya',     N'Selçuklu',    DATEADD(DAY,  -50, @bugun)),
       (N'Fatma',  N'Koç',    'fatma.koc@mail.com',    N'Eskişehir', N'Tepebaşı',    DATEADD(DAY,  -40, @bugun)),
       (N'Hakan',  N'Polat',  'hakan.polat@mail.com',  N'İstanbul',  N'Üsküdar',     DATEADD(DAY,  -30, @bugun)),
       (N'Zeynep', N'Kurt',   'zeynep.kurt@mail.com',  N'Ankara',    N'Yenimahalle', DATEADD(DAY,  -20, @bugun)),
       (N'Oğuz',   N'Aksoy',  NULL,                    N'Kocaeli',   N'İzmit',       DATEADD(DAY,  -15, @bugun)),
       (N'Deniz',  N'Erdem',  'deniz.erdem@mail.com',  N'Adana',     N'Seyhan',      DATEADD(DAY,  -10, @bugun)),
       (N'Gizem',  N'Tekin',  'gizem.tekin@mail.com',  N'Samsun',    N'Atakum',      DATEADD(DAY,   -5, @bugun));

INSERT INTO dbo.MusteriTelefon (MusteriID, Telefon)
SELECT m.MusteriID, v.Telefon
FROM (VALUES
    (N'Ayşe',   N'Yılmaz', '05321112233'), (N'Ayşe',  N'Yılmaz', '02164445566'),
    (N'Mehmet', N'Kaya',   '05332223344'),
    (N'Can',    N'Öztürk', '05343334455'),
    (N'Elif',   N'Şahin',  '05354445566'), (N'Elif',  N'Şahin',  '02125556677'),
    (N'Burak',  N'Çelik',  '05365556677'),
    (N'Ayten',  N'Arslan', '05376667788'),
    (N'Emre',   N'Doğan',  '05387778899'), (N'Emre',  N'Doğan',  '05428889900'), (N'Emre', N'Doğan', '02423334455'),
    (N'Selin',  N'Aydın',  '05399990011'),
    (N'Murat',  N'Yıldız', '05051112233'),
    (N'Fatma',  N'Koç',    '05062223344'),
    (N'Hakan',  N'Polat',  '05073334455'), (N'Hakan', N'Polat',  '02166667788'),
    (N'Zeynep', N'Kurt',   '05084445566'),
    (N'Oğuz',   N'Aksoy',  '05095556677'),
    (N'Deniz',  N'Erdem',  '05306667788'),
    (N'Gizem',  N'Tekin',  '05317778899')
) v (Ad, Soyad, Telefon)
JOIN dbo.Musteri m ON m.Ad = v.Ad AND m.Soyad = v.Soyad;

-- ---------- Kampanya (3) ve UrunKampanya (8) ----------
-- Sezon Indirimi: 10 gun once basladi, 20 gun sonra bitecek (AKTIF)
-- Efsane Gunler : 40-35 gun once (BITMIS)
-- Bayram Firsati: 25 gun sonra baslayacak (GELECEK)
INSERT INTO dbo.Kampanya (KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi)
VALUES (N'Sezon İndirimi', 15, DATEADD(DAY, -10, @gun), DATEADD(DAY, 20, @gun)),
       (N'Efsane Günler',  20, DATEADD(DAY, -40, @gun), DATEADD(DAY, -35, @gun)),
       (N'Bayram Fırsatı', 10, DATEADD(DAY,  25, @gun), DATEADD(DAY, 40, @gun));

INSERT INTO dbo.UrunKampanya (UrunID, KampanyaID)
SELECT u.UrunID, c.KampanyaID
FROM (VALUES
    (N'Sezon İndirimi', N'Galaxy S24'),
    (N'Sezon İndirimi', N'AirPods Pro 2'),
    (N'Sezon İndirimi', N'Xiaomi Pad 6'),
    (N'Sezon İndirimi', N'MX Master 3S Mouse'),
    (N'Efsane Günler',  N'MacBook Air M3'),
    (N'Efsane Günler',  N'WH-1000XM5'),
    (N'Bayram Fırsatı', N'iPhone 15 Pro'),
    (N'Bayram Fırsatı', N'Galaxy Tab S9 FE')
) v (Kampanya, UrunAdi)
JOIN dbo.Kampanya c ON c.KampanyaAdi = v.Kampanya
JOIN dbo.Urun     u ON u.UrunAdi     = v.UrunAdi;

-- ---------- Satis (12) ----------
-- ToplamTutar yazilmiyor (varsayilan 0), SatisDetay eklenince trigger hesapliyor.
DECLARE @s1 INT, @s2 INT, @s3 INT, @s4 INT, @s5 INT, @s6 INT,
        @s7 INT, @s8 INT, @s9 INT, @s10 INT, @s11 INT, @s12 INT;

INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @ahmet, DATEADD(HOUR, 11, DATEADD(DAY, -85, @bugun)), N'KrediKarti' FROM dbo.Musteri WHERE Ad = N'Ayşe'   AND Soyad = N'Yılmaz';
SET @s1 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @merve, DATEADD(HOUR, 15, DATEADD(DAY, -72, @bugun)), N'Nakit'      FROM dbo.Musteri WHERE Ad = N'Mehmet' AND Soyad = N'Kaya';
SET @s2 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @ahmet, DATEADD(HOUR, 10, DATEADD(DAY, -60, @bugun)), N'Havale'     FROM dbo.Musteri WHERE Ad = N'Can'    AND Soyad = N'Öztürk';
SET @s3 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @merve, DATEADD(HOUR, 13, DATEADD(DAY, -38, @bugun)), N'KrediKarti' FROM dbo.Musteri WHERE Ad = N'Elif'   AND Soyad = N'Şahin';
SET @s4 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @ahmet, DATEADD(HOUR, 17, DATEADD(DAY, -37, @bugun)), N'KrediKarti' FROM dbo.Musteri WHERE Ad = N'Burak'  AND Soyad = N'Çelik';
SET @s5 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @merve, DATEADD(HOUR, 12, DATEADD(DAY, -25, @bugun)), N'Nakit'      FROM dbo.Musteri WHERE Ad = N'Ayten'  AND Soyad = N'Arslan';
SET @s6 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @ahmet, DATEADD(HOUR, 16, DATEADD(DAY, -20, @bugun)), N'KrediKarti' FROM dbo.Musteri WHERE Ad = N'Emre'   AND Soyad = N'Doğan';
SET @s7 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @merve, DATEADD(HOUR, 14, DATEADD(DAY, -14, @bugun)), N'Havale'     FROM dbo.Musteri WHERE Ad = N'Selin'  AND Soyad = N'Aydın';
SET @s8 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @ahmet, DATEADD(HOUR, 18, DATEADD(DAY,  -8, @bugun)), N'KrediKarti' FROM dbo.Musteri WHERE Ad = N'Ayşe'   AND Soyad = N'Yılmaz';
SET @s9 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @merve, DATEADD(HOUR, 11, DATEADD(DAY,  -5, @bugun)), N'Nakit'      FROM dbo.Musteri WHERE Ad = N'Murat'  AND Soyad = N'Yıldız';
SET @s10 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @ahmet, DATEADD(HOUR, 15, DATEADD(DAY,  -3, @bugun)), N'KrediKarti' FROM dbo.Musteri WHERE Ad = N'Fatma'  AND Soyad = N'Koç';
SET @s11 = SCOPE_IDENTITY();
INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
SELECT MusteriID, @merve, DATEADD(HOUR, 10, DATEADD(DAY,  -1, @bugun)), N'Havale'     FROM dbo.Musteri WHERE Ad = N'Hakan'  AND Soyad = N'Polat';
SET @s12 = SCOPE_IDENTITY();

-- ---------- SatisDetay (25) ----------
-- BirimFiyat satis anindaki fiyat. Satis tarihinde urunun aktif kampanyasi varsa indirimli fiyat yazildi (K20):
--   s4, s5 Efsane Gunler (%20) icinde: MacBook 43999.20, WH-1000XM5 10399.20
--   s9-s12 Sezon Indirimi (%15) icinde: Galaxy S24 36549.15, AirPods 7649.15, Xiaomi Pad 9774.15, MX Master 3399.15
-- Hepsi tek INSERT'te: trigger cok satirli eklemeyi de yapmis olur.
INSERT INTO dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat)
SELECT v.SatisID, u.UrunID, v.Adet, v.BirimFiyat
FROM (VALUES
    (@s1,  N'iPhone 15',               1, 52999.00),
    (@s1,  N'AirPods Pro 2',           1,  8999.00),
    (@s2,  N'Redmi Note 13',           2, 11999.00),
    (@s2,  N'MX Keys Klavye',          1,  4499.00),
    (@s3,  N'ThinkPad E14',            1, 38999.00),
    (@s3,  N'MX Master 3S Mouse',      1,  3999.00),
    (@s3,  N'MX Keys Klavye',          1,  4499.00),
    (@s4,  N'MacBook Air M3',          1, 43999.20),
    (@s4,  N'WH-1000XM5',              1, 10399.20),
    (@s5,  N'MacBook Air M3',          2, 43999.20),
    (@s5,  N'Apple 20W Şarj Adaptörü', 2,   899.00),
    (@s6,  N'Galaxy A55',              1, 18999.00),
    (@s6,  N'Galaxy Buds2 Pro',        1,  5499.00),
    (@s7,  N'iPhone 15 Pro',           1, 67999.00),
    (@s7,  N'Apple 20W Şarj Adaptörü', 1,   899.00),
    (@s7,  N'AirPods Pro 2',           1,  8999.00),
    (@s8,  N'Galaxy Book4',            1, 36999.00),
    (@s8,  N'IdeaPad Slim 5',          1, 32999.00),
    (@s9,  N'Galaxy S24',              1, 36549.15),
    (@s9,  N'AirPods Pro 2',           1,  7649.15),
    (@s10, N'Xiaomi Pad 6',            1,  9774.15),
    (@s10, N'MX Master 3S Mouse',      1,  3399.15),
    (@s11, N'WH-1000XM5',              1, 12999.00),
    (@s12, N'Galaxy S24',              1, 36549.15),
    (@s12, N'iPad 10. Nesil',          1, 17999.00)
) v (SatisID, UrunAdi, Adet, BirimFiyat)
JOIN dbo.Urun u ON u.UrunAdi = v.UrunAdi;

COMMIT;
GO
