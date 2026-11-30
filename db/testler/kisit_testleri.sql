-- kisit_testleri.sql : Kisit testleri T1-T4 (FK, CHECK, UNIQUE, filtreli UNIQUE) - Asama 2
-- SSMS'te F5, sonuclar Messages'ta (GECTI / KALDI). Her test kendi verisini ekler, sonda ROLLBACK.
-- Hata no ve kisit adi ikisi de tutarsa GECTI. 547: FK/CHECK, 2627: UNIQUE/PK, 2601: unique index
-- Test verisi: @k kullanici, @kat kategori, @m marka, @u urun (fiyat 10, stok 10),
--              @mu musteri (_kisit@test.com), @s bos satis

USE TeknolojiMagazasi;
GO

-- filtreli index icin gerekli (sqlcmd'de kapali geliyor)
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#HataBekle')      IS NOT NULL DROP PROCEDURE #HataBekle;
IF OBJECT_ID(N'tempdb..#HataBeklenmez')  IS NOT NULL DROP PROCEDURE #HataBeklenmez;
IF OBJECT_ID(N'tempdb..#KisitVerisiKur') IS NOT NULL DROP PROCEDURE #KisitVerisiKur;
GO

-- test verisi
CREATE PROCEDURE #KisitVerisiKur
    @k INT OUTPUT, @kat INT OUTPUT, @m INT OUTPUT, @u INT OUTPUT, @mu INT OUTPUT, @s INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rol INT;

    INSERT dbo.Rol (RolAdi) VALUES (N'_KisitRol');                     SET @rol = SCOPE_IDENTITY();
    INSERT dbo.Kullanici (RolID, KullaniciAdi, SifreHash, AdSoyad)
        VALUES (@rol, N'_kisit_kullanici', 'x', N'Kisit Test');         SET @k   = SCOPE_IDENTITY();
    INSERT dbo.Kategori (KategoriAdi) VALUES (N'_KisitKategori');      SET @kat = SCOPE_IDENTITY();
    INSERT dbo.Marka (MarkaAdi) VALUES (N'_KisitMarka');               SET @m   = SCOPE_IDENTITY();
    INSERT dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi)
        VALUES (@kat, @m, N'_Kisit Urun', 10, 10);                      SET @u   = SCOPE_IDENTITY();
    INSERT dbo.Musteri (Ad, Soyad, Email, Il, Ilce)
        VALUES (N'Kisit', N'Test', '_kisit@test.com', N'Ankara', N'Cankaya');
    SET @mu = SCOPE_IDENTITY();
    INSERT dbo.Satis (MusteriID, KullaniciID, OdemeTipi) VALUES (@mu, @k, N'Nakit');
    SET @s = SCOPE_IDENTITY();
END
GO

-- @Sql hata vermeli (hata no + kisit adi kontrol edilir)
CREATE PROCEDURE #HataBekle
    @Kod NVARCHAR(10), @Aciklama NVARCHAR(200), @Sql NVARCHAR(MAX), @BeklenenHata INT, @Kisit SYSNAME
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @k INT, @kat INT, @m INT, @u INT, @mu INT, @s INT;
    BEGIN TRY
        BEGIN TRAN;
        EXEC #KisitVerisiKur @k OUTPUT, @kat OUTPUT, @m OUTPUT, @u OUTPUT, @mu OUTPUT, @s OUTPUT;
        EXEC sp_executesql @Sql, N'@k INT, @kat INT, @m INT, @u INT, @mu INT, @s INT', @k, @kat, @m, @u, @mu, @s;
        ROLLBACK;
        PRINT CONCAT(N'KALDI  ', @Kod, N'  ', @Aciklama, N': hata bekleniyordu, gelmedi');
    END TRY
    BEGIN CATCH
        DECLARE @no INT = ERROR_NUMBER(), @mesaj NVARCHAR(4000) = ERROR_MESSAGE();
        IF @@TRANCOUNT > 0 ROLLBACK;
        IF @no = @BeklenenHata AND CHARINDEX(@Kisit, @mesaj) > 0
            PRINT CONCAT(N'GECTI  ', @Kod, N'  ', @Aciklama, N' -> ', @Kisit);
        ELSE
            PRINT CONCAT(N'KALDI  ', @Kod, N'  ', @Aciklama, N': beklenen ', @BeklenenHata, N' (', @Kisit,
                         N'), gelen ', @no, N': ', @mesaj);
    END CATCH
END
GO

-- @Sql hata vermemeli
CREATE PROCEDURE #HataBeklenmez
    @Kod NVARCHAR(10), @Aciklama NVARCHAR(200), @Sql NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @k INT, @kat INT, @m INT, @u INT, @mu INT, @s INT;
    BEGIN TRY
        BEGIN TRAN;
        EXEC #KisitVerisiKur @k OUTPUT, @kat OUTPUT, @m OUTPUT, @u OUTPUT, @mu OUTPUT, @s OUTPUT;
        EXEC sp_executesql @Sql, N'@k INT, @kat INT, @m INT, @u INT, @mu INT, @s INT', @k, @kat, @m, @u, @mu, @s;
        ROLLBACK;
        PRINT CONCAT(N'GECTI  ', @Kod, N'  ', @Aciklama);
    END TRY
    BEGIN CATCH
        DECLARE @mesaj NVARCHAR(4000) = ERROR_MESSAGE();
        IF @@TRANCOUNT > 0 ROLLBACK;
        PRINT CONCAT(N'KALDI  ', @Kod, N'  ', @Aciklama, N': hata beklenmiyordu, gelen: ', @mesaj);
    END CATCH
END
GO

-- T1: FK
PRINT N'===== T1: FOREIGN KEY =====';

EXEC #HataBekle N'T1a', N'Olmayan kategoriyle urun',
     N'INSERT dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat) VALUES (-1, @m, N''X'', 10);',
     547, N'FK_Urun_Kategori';

EXEC #HataBekle N'T1b', N'Olmayan markayla urun',
     N'INSERT dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat) VALUES (@kat, -1, N''X'', 10);',
     547, N'FK_Urun_Marka';

EXEC #HataBekle N'T1c', N'Olmayan rolle kullanici',
     N'INSERT dbo.Kullanici (RolID, KullaniciAdi, SifreHash, AdSoyad) VALUES (-1, N''_kisit_yeni'', ''x'', N''X'');',
     547, N'FK_Kullanici_Rol';

EXEC #HataBekle N'T1d', N'Olmayan musteriye telefon',
     N'INSERT dbo.MusteriTelefon (MusteriID, Telefon) VALUES (-1, ''5550000000'');',
     547, N'FK_MusteriTelefon_Musteri';

EXEC #HataBekle N'T1e', N'Olmayan musteriyle satis',
     N'INSERT dbo.Satis (MusteriID, KullaniciID, OdemeTipi) VALUES (-1, @k, N''Nakit'');',
     547, N'FK_Satis_Musteri';

EXEC #HataBekle N'T1f', N'Olmayan kullaniciyla satis',
     N'INSERT dbo.Satis (MusteriID, KullaniciID, OdemeTipi) VALUES (@mu, -1, N''Nakit'');',
     547, N'FK_Satis_Kullanici';

EXEC #HataBekle N'T1g', N'Olmayan urunle satis satiri',
     N'INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s, -1, 1, 10);',
     547, N'FK_SatisDetay_Urun';

EXEC #HataBekle N'T1h', N'Olmayan kampanyaya urun baglama',
     N'INSERT dbo.UrunKampanya (UrunID, KampanyaID) VALUES (@u, -1);',
     547, N'FK_UrunKampanya_Kampanya';

EXEC #HataBekle N'T1i', N'Urunu olan kategoriyi silme',
     N'DELETE dbo.Kategori WHERE KategoriID = @kat;',
     547, N'FK_Urun_Kategori';

EXEC #HataBekle N'T1j', N'Kullanicisi olan rolu silme',
     N'DELETE dbo.Rol WHERE RolID = (SELECT RolID FROM dbo.Kullanici WHERE KullaniciID = @k);',
     547, N'FK_Kullanici_Rol';
GO

-- T2: CHECK
PRINT N'===== T2: CHECK =====';

EXEC #HataBekle N'T2a', N'Negatif fiyat',
     N'INSERT dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat) VALUES (@kat, @m, N''X'', -1);',
     547, N'CK_Urun_Fiyat';

EXEC #HataBekle N'T2b', N'Negatif stok',
     N'UPDATE dbo.Urun SET StokAdedi = -1 WHERE UrunID = @u;',
     547, N'CK_Urun_StokAdedi';

EXEC #HataBekle N'T2c', N'Negatif garanti suresi',
     N'UPDATE dbo.Urun SET GarantiSuresi = -1 WHERE UrunID = @u;',
     547, N'CK_Urun_Garanti';

EXEC #HataBekle N'T2d', N'Gecersiz odeme tipi',
     N'INSERT dbo.Satis (MusteriID, KullaniciID, OdemeTipi) VALUES (@mu, @k, N''Bitcoin'');',
     547, N'CK_Satis_OdemeTipi';

EXEC #HataBekle N'T2e', N'Negatif toplam tutar',
     N'UPDATE dbo.Satis SET ToplamTutar = -1 WHERE SatisID = @s;',
     547, N'CK_Satis_ToplamTutar';

EXEC #HataBekle N'T2f', N'Sifir adetli satis satiri',
     N'INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s, @u, 0, 10);',
     547, N'CK_SatisDetay_Adet';

EXEC #HataBekle N'T2g', N'Negatif birim fiyat',
     N'INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s, @u, 1, -1);',
     547, N'CK_SatisDetay_BirimFiyat';

EXEC #HataBekle N'T2h', N'@ icermeyen e-posta',
     N'INSERT dbo.Musteri (Ad, Soyad, Email, Il, Ilce) VALUES (N''A'', N''B'', ''gecersiz-eposta'', N''Ankara'', N''Cankaya'');',
     547, N'CK_Musteri_Email';

EXEC #HataBekle N'T2i', N'100''den buyuk indirim orani',
     N'INSERT dbo.Kampanya (KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi) VALUES (N''X'', 150, ''2026-01-01'', ''2026-01-31'');',
     547, N'CK_Kampanya_IndirimOrani';

EXEC #HataBekle N'T2j', N'Bitisi baslangictan once kampanya',
     N'INSERT dbo.Kampanya (KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi) VALUES (N''X'', 10, ''2026-02-01'', ''2026-01-01'');',
     547, N'CK_Kampanya_Tarih';
GO

-- T3: UNIQUE / PK
PRINT N'===== T3: UNIQUE =====';

EXEC #HataBekle N'T3a', N'Ayni rol adi',
     N'INSERT dbo.Rol (RolAdi) VALUES (N''_KisitRol'');',
     2627, N'UQ_Rol_RolAdi';

EXEC #HataBekle N'T3b', N'Ayni kullanici adi',
     N'INSERT dbo.Kullanici (RolID, KullaniciAdi, SifreHash, AdSoyad)
       SELECT RolID, N''_kisit_kullanici'', ''x'', N''X'' FROM dbo.Kullanici WHERE KullaniciID = @k;',
     2627, N'UQ_Kullanici_KullaniciAdi';

EXEC #HataBekle N'T3c', N'Ayni kategori adi',
     N'INSERT dbo.Kategori (KategoriAdi) VALUES (N''_KisitKategori'');',
     2627, N'UQ_Kategori_KategoriAdi';

EXEC #HataBekle N'T3d', N'Ayni marka adi',
     N'INSERT dbo.Marka (MarkaAdi) VALUES (N''_KisitMarka'');',
     2627, N'UQ_Marka_MarkaAdi';

EXEC #HataBekle N'T3e', N'Ayni musteriye ayni telefon iki kez',
     N'INSERT dbo.MusteriTelefon (MusteriID, Telefon) VALUES (@mu, ''5550000000'');
       INSERT dbo.MusteriTelefon (MusteriID, Telefon) VALUES (@mu, ''5550000000'');',
     2627, N'PK_MusteriTelefon';

EXEC #HataBekle N'T3f', N'Ayni satista ayni urun iki satir',
     N'INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s, @u, 1, 10);
       INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s, @u, 1, 10);',
     2627, N'PK_SatisDetay';
GO

-- T4: filtreli UNIQUE (UX_Musteri_Email), NULL'lar serbest
PRINT N'===== T4: Filtreli UNIQUE (Email) =====';

EXEC #HataBekle N'T4a', N'Ayni e-postayla ikinci musteri',
     N'INSERT dbo.Musteri (Ad, Soyad, Email, Il, Ilce) VALUES (N''A'', N''B'', ''_kisit@test.com'', N''Izmir'', N''Konak'');',
     2601, N'UX_Musteri_Email';

EXEC #HataBeklenmez N'T4b', N'E-postasiz (NULL) iki musteri eklenebilir',
     N'INSERT dbo.Musteri (Ad, Soyad, Email, Il, Ilce) VALUES (N''A'', N''B'', NULL, N''Izmir'', N''Konak''),
                                                              (N''C'', N''D'', NULL, N''Izmir'', N''Konak'');';

EXEC #HataBeklenmez N'T4c', N'Farkli e-postayla musteri eklenebilir',
     N'INSERT dbo.Musteri (Ad, Soyad, Email, Il, Ilce) VALUES (N''A'', N''B'', ''_baska@test.com'', N''Izmir'', N''Konak'');';
GO

DROP PROCEDURE #HataBekle;
DROP PROCEDURE #HataBeklenmez;
DROP PROCEDURE #KisitVerisiKur;
PRINT N'===== Bitti. KALDI satiri yoksa tum testler gecti. =====';
GO
