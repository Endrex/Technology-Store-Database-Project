-- trigger_testleri.sql : 5 trigger'in testleri
-- Calistirma: SSMS'te dosyayi acilir, F5. Sonuclar Messages sekmesinde GECTI / KALDI olarak yazilir.
-- Her senaryo BEGIN TRAN ... ROLLBACK icinde kendi minimal test verisiyle calisir;
-- veritabaninda hicbir sey kalmaz, ornek veri olsa da olmasa da calisir.
-- db_kur.py bu klasoru calistirmaz!!!!
--
-- Test verisi (#TestVerisiKur her senaryoda yeniden olusturur):
--   Urun  @u1: Fiyat 100, Stok 5      Urun @u2: Fiyat 50, Stok 10
--   Musteri @mu ve ona ait iki bos satis: @s1, @s2 (ToplamTutar 0)

USE TeknolojiMagazasi;
GO

-- Filtreli index (UX_Musteri_Email) olan tabloya yazmak icin bu iki ayar ON olmali.
-- SSMS ve pyodbc zaten ON acar; sqlcmd gibi araclarda kapali gelebilir.
SET ANSI_NULLS ON;
SET QUOTED_IDENTIFIER ON;
SET NOCOUNT ON;
GO

-- Yardimci: test verisini ekler. Gecici procedure (#) oturum kapaninca kendiliginden silinir.
IF OBJECT_ID(N'tempdb..#TestVerisiKur') IS NOT NULL DROP PROCEDURE #TestVerisiKur;
GO
CREATE PROCEDURE #TestVerisiKur
    @u1 INT OUTPUT, @u2 INT OUTPUT, @mu INT OUTPUT, @s1 INT OUTPUT, @s2 INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @rol INT, @k INT, @kat INT, @m INT;

    INSERT dbo.Rol (RolAdi) VALUES (N'_TestRol');                      SET @rol = SCOPE_IDENTITY();
    INSERT dbo.Kullanici (RolID, KullaniciAdi, SifreHash, AdSoyad)
        VALUES (@rol, N'_test_kullanici', 'x', N'Test Kullanici');      SET @k   = SCOPE_IDENTITY();
    INSERT dbo.Kategori (KategoriAdi) VALUES (N'_TestKategori');       SET @kat = SCOPE_IDENTITY();
    INSERT dbo.Marka (MarkaAdi) VALUES (N'_TestMarka');                SET @m   = SCOPE_IDENTITY();

    INSERT dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi)
        VALUES (@kat, @m, N'_Test Urun 1', 100, 5);                     SET @u1 = SCOPE_IDENTITY();
    INSERT dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi)
        VALUES (@kat, @m, N'_Test Urun 2', 50, 10);                     SET @u2 = SCOPE_IDENTITY();

    INSERT dbo.Musteri (Ad, Soyad, Il, Ilce) VALUES (N'Test', N'Musteri', N'Ankara', N'Cankaya');
    SET @mu = SCOPE_IDENTITY();

    INSERT dbo.Satis (MusteriID, KullaniciID, OdemeTipi) VALUES (@mu, @k, N'Nakit');  SET @s1 = SCOPE_IDENTITY();
    INSERT dbo.Satis (MusteriID, KullaniciID, OdemeTipi) VALUES (@mu, @k, N'Nakit');  SET @s2 = SCOPE_IDENTITY();
END
GO

PRINT N'===== trg_SatisDetay_Ekle =====';
GO

-- T5a: Tek satir eklenince stok duser, ToplamTutar artar
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;

    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 3, 100);

    DECLARE @stok INT = (SELECT StokAdedi FROM dbo.Urun WHERE UrunID = @u1);
    DECLARE @toplam DECIMAL(12,2) = (SELECT ToplamTutar FROM dbo.Satis WHERE SatisID = @s1);
    IF @stok = 2 AND @toplam = 300
        PRINT N'GECTI  T5a  Tek satir: stok 5 -> 2, toplam 300';
    ELSE
        PRINT CONCAT(N'KALDI  T5a  Tek satir: stok=', @stok, N' (beklenen 2), toplam=', @toplam, N' (beklenen 300)');
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  T5a  Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
GO

-- T5b: Tek INSERT'te cok satir; iki farkli satista ayni urun
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;

    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat)
    VALUES (@s1, @u1, 2, 100), (@s2, @u1, 3, 100), (@s1, @u2, 4, 50);

    DECLARE @stok1 INT = (SELECT StokAdedi FROM dbo.Urun WHERE UrunID = @u1);
    DECLARE @stok2 INT = (SELECT StokAdedi FROM dbo.Urun WHERE UrunID = @u2);
    DECLARE @top1 DECIMAL(12,2) = (SELECT ToplamTutar FROM dbo.Satis WHERE SatisID = @s1);
    DECLARE @top2 DECIMAL(12,2) = (SELECT ToplamTutar FROM dbo.Satis WHERE SatisID = @s2);
    IF @stok1 = 0 AND @stok2 = 6 AND @top1 = 400 AND @top2 = 300
        PRINT N'GECTI  T5b  Cok satir: stoklar 0 ve 6, toplamlar 400 ve 300';
    ELSE
        PRINT CONCAT(N'KALDI  T5b  Cok satir: stoklar=', @stok1, N'/', @stok2, N' (beklenen 0/6), toplamlar=',
                     @top1, N'/', @top2, N' (beklenen 400/300)');
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  T5b  Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
GO

-- T6a: Stoktan fazla adet -> 50001, transaction geri alinir (hicbir sey yazilmaz)
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;

    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 6, 100);

    PRINT N'KALDI  T6a  Stoktan fazla adet: hata bekleniyordu, gelmedi';
    ROLLBACK;
END TRY
BEGIN CATCH
    -- @@TRANCOUNT = 0: trigger transaction'i geri aldi, eklenen hicbir sey kalmadi
    IF ERROR_NUMBER() = 50001 AND @@TRANCOUNT = 0
        PRINT N'GECTI  T6a  Stoktan fazla adet (6 > 5): 50001, islem geri alindi';
    ELSE
        PRINT CONCAT(N'KALDI  T6a  Beklenen 50001, gelen ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH
GO

-- T6b: Satirlar tek tek yetiyor ama toplamda stok yetmiyor (3 + 3 > 5) -> 50001
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;

    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 3, 100), (@s2, @u1, 3, 100);

    PRINT N'KALDI  T6b  Toplamda yetersiz stok: hata bekleniyordu, gelmedi';
    ROLLBACK;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 50001 AND @@TRANCOUNT = 0
        PRINT N'GECTI  T6b  Toplamda yetersiz stok (3 + 3 > 5): 50001, islem geri alindi';
    ELSE
        PRINT CONCAT(N'KALDI  T6b  Beklenen 50001, gelen ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH
GO

PRINT N'===== trg_Urun_Sil / trg_Musteri_Sil =====';
GO

-- T7a: Satisi olan urun silinemez -> 50003
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 1, 100);

    DELETE dbo.Urun WHERE UrunID = @u1;

    PRINT N'KALDI  T7a  Satisi olan urun silindi, hata bekleniyordu';
    ROLLBACK;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 50003 AND @@TRANCOUNT = 0
        PRINT N'GECTI  T7a  Satisi olan urun silinemedi: 50003';
    ELSE
        PRINT CONCAT(N'KALDI  T7a  Beklenen 50003, gelen ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH
GO

-- T7b: Satisi olan musteri silinemez -> 50002
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;

    DELETE dbo.Musteri WHERE MusteriID = @mu;

    PRINT N'KALDI  T7b  Satisi olan musteri silindi, hata bekleniyordu';
    ROLLBACK;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 50002 AND @@TRANCOUNT = 0
        PRINT N'GECTI  T7b  Satisi olan musteri silinemedi: 50002';
    ELSE
        PRINT CONCAT(N'KALDI  T7b  Beklenen 50002, gelen ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH
GO

-- T8: Satissiz urun arsive yazilir, kampanya baglantisi temizlenir, Urun'dan silinir.
--     SilenKullanici, backend'in SESSION_CONTEXT ile verdigi addir (K21).
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT, @kmp INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.Kampanya (KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi)
        VALUES (N'_Test Kampanya', 10, '2026-01-01', '2026-12-31');
    SET @kmp = SCOPE_IDENTITY();
    INSERT dbo.UrunKampanya (UrunID, KampanyaID) VALUES (@u2, @kmp);

    EXEC sp_set_session_context @key = N'KullaniciAdi', @value = N'_test_admin';
    DELETE dbo.Urun WHERE UrunID = @u2;

    IF EXISTS (SELECT 1 FROM dbo.SilinmisUrunKayitlari
               WHERE UrunID = @u2 AND UrunAdi = N'_Test Urun 2' AND StokAdedi = 10 AND SilenKullanici = N'_test_admin')
       AND NOT EXISTS (SELECT 1 FROM dbo.Urun WHERE UrunID = @u2)
       AND NOT EXISTS (SELECT 1 FROM dbo.UrunKampanya WHERE UrunID = @u2)
        PRINT N'GECTI  T8   Satissiz urun arsive yazildi (silen: _test_admin), kampanya baglantisi ve urun silindi';
    ELSE
        PRINT N'KALDI  T8   Arsiv kaydi eksik/yanlis ya da urun/kampanya baglantisi hala duruyor';
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  T8   Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
EXEC sp_set_session_context @key = N'KullaniciAdi', @value = NULL;
GO

-- T9: Satissiz musteri telefonlariyla arsive yazilir, telefonlari ve kendisi silinir
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT, @m2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.Musteri (Ad, Soyad, Il, Ilce) VALUES (N'Silinecek', N'Musteri', N'Izmir', N'Konak');
    SET @m2 = SCOPE_IDENTITY();
    INSERT dbo.MusteriTelefon (MusteriID, Telefon) VALUES (@m2, '5551112233'), (@m2, '5554445566');

    DELETE dbo.Musteri WHERE MusteriID = @m2;

    -- STRING_AGG sirasi garanti degil; iki numaranin da metinde olmasi yeterli
    DECLARE @tel VARCHAR(500) = (SELECT Telefonlar FROM dbo.SilinmisMusteriKayitlari WHERE MusteriID = @m2);
    IF CHARINDEX('5551112233', @tel) > 0 AND CHARINDEX('5554445566', @tel) > 0
       AND NOT EXISTS (SELECT 1 FROM dbo.Musteri WHERE MusteriID = @m2)
       AND NOT EXISTS (SELECT 1 FROM dbo.MusteriTelefon WHERE MusteriID = @m2)
        PRINT N'GECTI  T9   Satissiz musteri arsive yazildi (telefonlar: ' + @tel + N'), telefonlari ve kendisi silindi';
    ELSE
        PRINT CONCAT(N'KALDI  T9   Arsiv telefonlari=', ISNULL(@tel, N'(yok)'), N'; musteri/telefon satirlari kontrol edin');
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  T9   Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
GO

PRINT N'===== trg_SatisDetay_Guncelle =====';
GO

-- G1: Adet artarsa fark stoktan duser, toplam artar
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 2, 100);

    UPDATE dbo.SatisDetay SET Adet = 4 WHERE SatisID = @s1 AND UrunID = @u1;

    DECLARE @stok INT = (SELECT StokAdedi FROM dbo.Urun WHERE UrunID = @u1);
    DECLARE @toplam DECIMAL(12,2) = (SELECT ToplamTutar FROM dbo.Satis WHERE SatisID = @s1);
    IF @stok = 1 AND @toplam = 400
        PRINT N'GECTI  G1   Adet 2 -> 4: stok 3 -> 1, toplam 200 -> 400';
    ELSE
        PRINT CONCAT(N'KALDI  G1   stok=', @stok, N' (beklenen 1), toplam=', @toplam, N' (beklenen 400)');
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  G1   Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
GO

-- G2: Adet azalirsa fark stoga geri eklenir, toplam azalir
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 4, 100);

    UPDATE dbo.SatisDetay SET Adet = 1 WHERE SatisID = @s1 AND UrunID = @u1;

    DECLARE @stok INT = (SELECT StokAdedi FROM dbo.Urun WHERE UrunID = @u1);
    DECLARE @toplam DECIMAL(12,2) = (SELECT ToplamTutar FROM dbo.Satis WHERE SatisID = @s1);
    IF @stok = 4 AND @toplam = 100
        PRINT N'GECTI  G2   Adet 4 -> 1: stok 1 -> 4, toplam 400 -> 100';
    ELSE
        PRINT CONCAT(N'KALDI  G2   stok=', @stok, N' (beklenen 4), toplam=', @toplam, N' (beklenen 100)');
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  G2   Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
GO

-- G3: Adet artisina stok yetmiyorsa -> 50001
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 2, 100);

    UPDATE dbo.SatisDetay SET Adet = 9 WHERE SatisID = @s1 AND UrunID = @u1;

    PRINT N'KALDI  G3   Adet artisinda yetersiz stok: hata bekleniyordu, gelmedi';
    ROLLBACK;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 50001 AND @@TRANCOUNT = 0
        PRINT N'GECTI  G3   Adet 2 -> 9 (stokta 3 kaldi): 50001, islem geri alindi';
    ELSE
        PRINT CONCAT(N'KALDI  G3   Beklenen 50001, gelen ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH
GO

-- G4: Sadece BirimFiyat degisirse stok degismez, toplam guncellenir
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 2, 100);

    UPDATE dbo.SatisDetay SET BirimFiyat = 80 WHERE SatisID = @s1 AND UrunID = @u1;

    DECLARE @stok INT = (SELECT StokAdedi FROM dbo.Urun WHERE UrunID = @u1);
    DECLARE @toplam DECIMAL(12,2) = (SELECT ToplamTutar FROM dbo.Satis WHERE SatisID = @s1);
    IF @stok = 3 AND @toplam = 160
        PRINT N'GECTI  G4   BirimFiyat 100 -> 80: stok 3 kaldi, toplam 200 -> 160';
    ELSE
        PRINT CONCAT(N'KALDI  G4   stok=', @stok, N' (beklenen 3), toplam=', @toplam, N' (beklenen 160)');
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  G4   Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
GO

-- G5: Satir anahtari (UrunID) degistirilemez -> 50004
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 2, 100);

    UPDATE dbo.SatisDetay SET UrunID = @u2 WHERE SatisID = @s1 AND UrunID = @u1;

    PRINT N'KALDI  G5   UrunID degistirildi, hata bekleniyordu';
    ROLLBACK;
END TRY
BEGIN CATCH
    IF ERROR_NUMBER() = 50004 AND @@TRANCOUNT = 0
        PRINT N'GECTI  G5   UrunID degistirilemedi: 50004';
    ELSE
        PRINT CONCAT(N'KALDI  G5   Beklenen 50004, gelen ', ERROR_NUMBER(), N': ', ERROR_MESSAGE());
    IF @@TRANCOUNT > 0 ROLLBACK;
END CATCH
GO

PRINT N'===== trg_SatisDetay_Sil =====';
GO

-- S1: Satir silinince adet stoga doner, toplam azalir
BEGIN TRY
    BEGIN TRAN;
    DECLARE @u1 INT, @u2 INT, @mu INT, @s1 INT, @s2 INT;
    EXEC #TestVerisiKur @u1 OUTPUT, @u2 OUTPUT, @mu OUTPUT, @s1 OUTPUT, @s2 OUTPUT;
    INSERT dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (@s1, @u1, 2, 100), (@s1, @u2, 1, 50);

    DELETE dbo.SatisDetay WHERE SatisID = @s1 AND UrunID = @u1;

    DECLARE @stok INT = (SELECT StokAdedi FROM dbo.Urun WHERE UrunID = @u1);
    DECLARE @toplam DECIMAL(12,2) = (SELECT ToplamTutar FROM dbo.Satis WHERE SatisID = @s1);
    IF @stok = 5 AND @toplam = 50
        PRINT N'GECTI  S1   Satir silindi: stok 3 -> 5, toplam 250 -> 50';
    ELSE
        PRINT CONCAT(N'KALDI  S1   stok=', @stok, N' (beklenen 5), toplam=', @toplam, N' (beklenen 50)');
    ROLLBACK;
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK;
    PRINT N'KALDI  S1   Beklenmeyen hata: ' + ERROR_MESSAGE();
END CATCH
GO

DROP PROCEDURE #TestVerisiKur;
PRINT N'===== Bitti. KALDI satiri yoksa tum testler gecti. =====';
GO