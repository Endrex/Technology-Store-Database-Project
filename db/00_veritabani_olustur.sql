-- =============================================
-- 00_veritabani_olustur.sql
-- Varsa eski TeknolojiMagazasi veritabanini siler,
-- yenisini olusturur ve icine gecer.
-- db_kur.py bu dosyayi her kurulumda ilk calistirir.
-- =============================================

-- 1) master veritabanina gec.
-- Icinde bulundugumuz veritabanini silemeyiz,
-- bu yuzden once SQL Server'in sistem veritabanina geciyoruz.
USE master;
GO

-- 2) Veritabani zaten varsa sil.
-- DB_ID() veritabani varsa numarasini, yoksa NULL dondurur.
IF DB_ID(N'TeknolojiMagazasi') IS NOT NULL
BEGIN
    -- Acik baglantilari kapat (orn. SSMS'te acik kalan sorgu penceresi),
    -- yarim kalan islemleri geri al. Yoksa DROP hata verir.
    ALTER DATABASE TeknolojiMagazasi SET SINGLE_USER WITH ROLLBACK IMMEDIATE;

    -- Veritabanini tamamen sil.
    DROP DATABASE TeknolojiMagazasi;
END
GO

-- 3) Bos veritabanini olustur.
CREATE DATABASE TeknolojiMagazasi;
GO

-- 4) Yeni veritabanina gec.
-- Bundan sonra calisan tablo dosyalari master'a degil buraya yazilir.
USE TeknolojiMagazasi;
GO
