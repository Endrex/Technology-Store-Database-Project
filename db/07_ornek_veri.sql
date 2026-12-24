-- 07_ornek_veri.sql : Demo ve test icin ornek veri
-- Bos veritabaninda IDENTITY alanlar 1'den baslar; bu yuzden ID'ler dogrudan yazildi.
-- (Ornek: ilk kategori Telefon = 1, ilk marka Apple = 1. Satirlarin sonundaki yorumlar ID'nin karsiligidir.)
-- Tarihler bugune gore DATEADD ile hesaplanir; "aktif kampanya" ve "son 30 gun" her zaman dogru kalir.
SET NOCOUNT ON;

DECLARE @bugun DATE = GETDATE();

-- ---------- Kullanici (2) ----------
-- Satislarin "satici" sutunu icin. Aktif = 0 ve SifreHash gecersiz: bu hesaplarla giris yapilamaz.
-- RolID 2 = Calisan
INSERT INTO dbo.Kullanici (RolID, KullaniciAdi, SifreHash, AdSoyad, Aktif)
VALUES (2, N'ahmet.demir',  '-', N'Ahmet Demir',  0),
       (2, N'merve.yalcin', '-', N'Merve Yalçın', 0);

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
-- Stoklar satistan ONCEKI hali; asagida satislar eklenince trigger stogu dusurur.
-- Sonunda kritik stokta kalanlar: iPhone 15 Pro (3), MacBook Air M3 (2), Lenovo Tab P12 (4), WH-1000XM5 (0)
INSERT INTO dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi, GarantiSuresi)
VALUES
    (1, 1, N'iPhone 15',                52999.00, 13, 24),   --  1: Telefon, Apple
    (1, 1, N'iPhone 15 Pro',            67999.00,  4, 24),   --  2: Telefon, Apple
    (1, 2, N'Galaxy S24',               42999.00, 17, 24),   --  3: Telefon, Samsung
    (1, 2, N'Galaxy A55',               18999.00, 21, 24),   --  4: Telefon, Samsung
    (1, 3, N'Redmi Note 13',            11999.00, 27, 24),   --  5: Telefon, Xiaomi
    (1, 3, N'Xiaomi 14',                34999.00, 10, 24),   --  6: Telefon, Xiaomi
    (2, 1, N'MacBook Air M3',           54999.00,  5, 24),   --  7: Dizüstü Bilgisayar, Apple
    (2, 4, N'IdeaPad Slim 5',           32999.00,  9, 24),   --  8: Dizüstü Bilgisayar, Lenovo
    (2, 4, N'ThinkPad E14',             38999.00,  8, 36),   --  9: Dizüstü Bilgisayar, Lenovo
    (2, 2, N'Galaxy Book4',             36999.00,  7, 24),   -- 10: Dizüstü Bilgisayar, Samsung
    (3, 1, N'iPad 10. Nesil',           17999.00, 13, 24),   -- 11: Tablet, Apple
    (3, 2, N'Galaxy Tab S9 FE',         15999.00,  9, 24),   -- 12: Tablet, Samsung
    (3, 4, N'Lenovo Tab P12',           12999.00,  4, 24),   -- 13: Tablet, Lenovo
    (3, 3, N'Xiaomi Pad 6',             11499.00, 11, 24),   -- 14: Tablet, Xiaomi
    (4, 5, N'MX Master 3S Mouse',        3999.00, 32, 24),   -- 15: Aksesuar, Logitech
    (4, 5, N'MX Keys Klavye',            4499.00, 27, 24),   -- 16: Aksesuar, Logitech
    (4, 1, N'Apple 20W Şarj Adaptörü',    899.00, 43, 12),   -- 17: Aksesuar, Apple
    (5, 1, N'AirPods Pro 2',             8999.00, 21, 24),   -- 18: Kulaklık, Apple
    (5, 6, N'WH-1000XM5',               12999.00,  2, 24),   -- 19: Kulaklık, Sony
    (5, 2, N'Galaxy Buds2 Pro',          5499.00, 15, 24);   -- 20: Kulaklık, Samsung

-- ---------- Musteri (15) ve MusteriTelefon (20) ----------
INSERT INTO dbo.Musteri (Ad, Soyad, Email, Il, Ilce, KayitTarihi)
VALUES
    (N'Ayşe',    N'Yılmaz',  'ayse.yilmaz@mail.com',   N'İstanbul',   N'Kadıköy',      DATEADD(DAY, -120, @bugun)),   -- 1
    (N'Mehmet',  N'Kaya',    'mehmet.kaya@mail.com',   N'Ankara',     N'Çankaya',      DATEADD(DAY, -110, @bugun)),   -- 2
    (N'Can',     N'Öztürk',  NULL,                     N'İzmir',      N'Karşıyaka',    DATEADD(DAY, -100, @bugun)),   -- 3
    (N'Elif',    N'Şahin',   'elif.sahin@mail.com',    N'İstanbul',   N'Beşiktaş',     DATEADD(DAY,  -95, @bugun)),   -- 4
    (N'Burak',   N'Çelik',   'burak.celik@mail.com',   N'Bursa',      N'Nilüfer',      DATEADD(DAY,  -90, @bugun)),   -- 5
    (N'Ayten',   N'Arslan',  NULL,                     N'Ankara',     N'Keçiören',     DATEADD(DAY,  -80, @bugun)),   -- 6
    (N'Emre',    N'Doğan',   'emre.dogan@mail.com',    N'Antalya',    N'Muratpaşa',    DATEADD(DAY,  -70, @bugun)),   -- 7
    (N'Selin',   N'Aydın',   'selin.aydin@mail.com',   N'İzmir',      N'Bornova',      DATEADD(DAY,  -60, @bugun)),   -- 8
    (N'Murat',   N'Yıldız',  NULL,                     N'Konya',      N'Selçuklu',     DATEADD(DAY,  -50, @bugun)),   -- 9
    (N'Fatma',   N'Koç',     'fatma.koc@mail.com',     N'Eskişehir',  N'Tepebaşı',     DATEADD(DAY,  -40, @bugun)),   -- 10
    (N'Hakan',   N'Polat',   'hakan.polat@mail.com',   N'İstanbul',   N'Üsküdar',      DATEADD(DAY,  -30, @bugun)),   -- 11
    (N'Zeynep',  N'Kurt',    'zeynep.kurt@mail.com',   N'Ankara',     N'Yenimahalle',  DATEADD(DAY,  -20, @bugun)),   -- 12
    (N'Oğuz',    N'Aksoy',   NULL,                     N'Kocaeli',    N'İzmit',        DATEADD(DAY,  -15, @bugun)),   -- 13
    (N'Deniz',   N'Erdem',   'deniz.erdem@mail.com',   N'Adana',      N'Seyhan',       DATEADD(DAY,  -10, @bugun)),   -- 14
    (N'Gizem',   N'Tekin',   'gizem.tekin@mail.com',   N'Samsun',     N'Atakum',       DATEADD(DAY,   -5, @bugun));   -- 15

INSERT INTO dbo.MusteriTelefon (MusteriID, Telefon)
VALUES
    ( 1, '05321112233'),   -- Ayşe Yılmaz
    ( 1, '02164445566'),   -- Ayşe Yılmaz
    ( 2, '05332223344'),   -- Mehmet Kaya
    ( 3, '05343334455'),   -- Can Öztürk
    ( 4, '05354445566'),   -- Elif Şahin
    ( 4, '02125556677'),   -- Elif Şahin
    ( 5, '05365556677'),   -- Burak Çelik
    ( 6, '05376667788'),   -- Ayten Arslan
    ( 7, '05387778899'),   -- Emre Doğan
    ( 7, '05428889900'),   -- Emre Doğan
    ( 7, '02423334455'),   -- Emre Doğan
    ( 8, '05399990011'),   -- Selin Aydın
    ( 9, '05051112233'),   -- Murat Yıldız
    (10, '05062223344'),   -- Fatma Koç
    (11, '05073334455'),   -- Hakan Polat
    (11, '02166667788'),   -- Hakan Polat
    (12, '05084445566'),   -- Zeynep Kurt
    (13, '05095556677'),   -- Oğuz Aksoy
    (14, '05306667788'),   -- Deniz Erdem
    (15, '05317778899');   -- Gizem Tekin

-- ---------- Kampanya (3) ve UrunKampanya (8) ----------
-- Sezon Indirimi: 10 gun once basladi, 20 gun sonra bitecek (AKTIF)
-- Efsane Gunler : 40-35 gun once (BITMIS)
-- Bayram Firsati: 25 gun sonra baslayacak (GELECEK)
INSERT INTO dbo.Kampanya (KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi)
VALUES (N'Sezon İndirimi', 15, DATEADD(DAY, -10, @bugun), DATEADD(DAY, 20, @bugun)),
       (N'Efsane Günler',  20, DATEADD(DAY, -40, @bugun), DATEADD(DAY, -35, @bugun)),
       (N'Bayram Fırsatı', 10, DATEADD(DAY,  25, @bugun), DATEADD(DAY, 40, @bugun));

INSERT INTO dbo.UrunKampanya (UrunID, KampanyaID)
VALUES
    ( 3, 1),   -- Galaxy S24 - Sezon İndirimi
    (18, 1),   -- AirPods Pro 2 - Sezon İndirimi
    (14, 1),   -- Xiaomi Pad 6 - Sezon İndirimi
    (15, 1),   -- MX Master 3S Mouse - Sezon İndirimi
    ( 7, 2),   -- MacBook Air M3 - Efsane Günler
    (19, 2),   -- WH-1000XM5 - Efsane Günler
    ( 2, 3),   -- iPhone 15 Pro - Bayram Fırsatı
    (12, 3);   -- Galaxy Tab S9 FE - Bayram Fırsatı

-- ---------- Satis (12) ----------
-- KullaniciID: 1 = Ahmet, 2 = Merve. ToplamTutar yazilmaz (DEFAULT 0), asagida trigger hesaplar.
-- DATE tipine saat eklenemedigi icin once DATETIME'a cevrilir (CAST).
DECLARE @an DATETIME = CAST(@bugun AS DATETIME);   -- bugun 00:00

INSERT INTO dbo.Satis (MusteriID, KullaniciID, SatisTarihi, OdemeTipi)
VALUES
    ( 1, 1, DATEADD(HOUR, 11, DATEADD(DAY, -85, @an)), N'KrediKarti'),   -- 1: Ayşe Yılmaz
    ( 2, 2, DATEADD(HOUR, 15, DATEADD(DAY, -72, @an)), N'Nakit'),   -- 2: Mehmet Kaya
    ( 3, 1, DATEADD(HOUR, 10, DATEADD(DAY, -60, @an)), N'Havale'),   -- 3: Can Öztürk
    ( 4, 2, DATEADD(HOUR, 13, DATEADD(DAY, -38, @an)), N'KrediKarti'),   -- 4: Elif Şahin
    ( 5, 1, DATEADD(HOUR, 17, DATEADD(DAY, -37, @an)), N'KrediKarti'),   -- 5: Burak Çelik
    ( 6, 2, DATEADD(HOUR, 12, DATEADD(DAY, -25, @an)), N'Nakit'),   -- 6: Ayten Arslan
    ( 7, 1, DATEADD(HOUR, 16, DATEADD(DAY, -20, @an)), N'KrediKarti'),   -- 7: Emre Doğan
    ( 8, 2, DATEADD(HOUR, 14, DATEADD(DAY, -14, @an)), N'Havale'),   -- 8: Selin Aydın
    ( 1, 1, DATEADD(HOUR, 18, DATEADD(DAY,  -8, @an)), N'KrediKarti'),   -- 9: Ayşe Yılmaz
    ( 9, 2, DATEADD(HOUR, 11, DATEADD(DAY,  -5, @an)), N'Nakit'),   -- 10: Murat Yıldız
    (10, 1, DATEADD(HOUR, 15, DATEADD(DAY,  -3, @an)), N'KrediKarti'),   -- 11: Fatma Koç
    (11, 2, DATEADD(HOUR, 10, DATEADD(DAY,  -1, @an)), N'Havale');   -- 12: Hakan Polat

-- ---------- SatisDetay (25) ----------
-- BirimFiyat satis anindaki fiyattir; o gun kampanya varsa indirimli fiyat yazildi:
--   Satis 4 ve 5 : Efsane Gunler (%20)    Satis 9-12 : Sezon Indirimi (%15)
-- Hepsi tek INSERT'te eklenir; trg_SatisDetay_Ekle stoklari duser ve toplamlari hesaplar.
INSERT INTO dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat)
VALUES
    ( 1,  1, 1, 52999.00),   -- iPhone 15
    ( 1, 18, 1,  8999.00),   -- AirPods Pro 2
    ( 2,  5, 2, 11999.00),   -- Redmi Note 13
    ( 2, 16, 1,  4499.00),   -- MX Keys Klavye
    ( 3,  9, 1, 38999.00),   -- ThinkPad E14
    ( 3, 15, 1,  3999.00),   -- MX Master 3S Mouse
    ( 3, 16, 1,  4499.00),   -- MX Keys Klavye
    ( 4,  7, 1, 43999.20),   -- MacBook Air M3
    ( 4, 19, 1, 10399.20),   -- WH-1000XM5
    ( 5,  7, 2, 43999.20),   -- MacBook Air M3
    ( 5, 17, 2,   899.00),   -- Apple 20W Şarj Adaptörü
    ( 6,  4, 1, 18999.00),   -- Galaxy A55
    ( 6, 20, 1,  5499.00),   -- Galaxy Buds2 Pro
    ( 7,  2, 1, 67999.00),   -- iPhone 15 Pro
    ( 7, 17, 1,   899.00),   -- Apple 20W Şarj Adaptörü
    ( 7, 18, 1,  8999.00),   -- AirPods Pro 2
    ( 8, 10, 1, 36999.00),   -- Galaxy Book4
    ( 8,  8, 1, 32999.00),   -- IdeaPad Slim 5
    ( 9,  3, 1, 36549.15),   -- Galaxy S24
    ( 9, 18, 1,  7649.15),   -- AirPods Pro 2
    (10, 14, 1,  9774.15),   -- Xiaomi Pad 6
    (10, 15, 1,  3399.15),   -- MX Master 3S Mouse
    (11, 19, 1, 12999.00),   -- WH-1000XM5
    (12,  3, 1, 36549.15),   -- Galaxy S24
    (12, 11, 1, 17999.00);   -- iPad 10. Nesil
GO
