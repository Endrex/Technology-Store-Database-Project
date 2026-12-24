-- eski_nesneleri_sil.sql : scripts/db_guncelle.py tarafindan calistirilir.
-- Yalnizca trigger, procedure ve view'lar silinir. TABLOLARA VE VERILERE DOKUNMAZ.
-- Silinenlerin yeni halleri hemen ardindan db/ klasorundeki dosyalardan olusturulur.
IF OBJECT_ID('dbo.trg_SatisDetay_Ekle')     IS NOT NULL DROP TRIGGER dbo.trg_SatisDetay_Ekle;
IF OBJECT_ID('dbo.trg_SatisDetay_Guncelle') IS NOT NULL DROP TRIGGER dbo.trg_SatisDetay_Guncelle;
IF OBJECT_ID('dbo.trg_SatisDetay_Sil')      IS NOT NULL DROP TRIGGER dbo.trg_SatisDetay_Sil;
IF OBJECT_ID('dbo.trg_Urun_Sil')            IS NOT NULL DROP TRIGGER dbo.trg_Urun_Sil;
IF OBJECT_ID('dbo.trg_Musteri_Sil')         IS NOT NULL DROP TRIGGER dbo.trg_Musteri_Sil;
-- Onceki sade surumde vardi, artik kullanilmiyor
IF OBJECT_ID('dbo.trg_Musteri_Email')       IS NOT NULL DROP TRIGGER dbo.trg_Musteri_Email;

IF OBJECT_ID('dbo.usp_MusteriAra')          IS NOT NULL DROP PROCEDURE dbo.usp_MusteriAra;
IF OBJECT_ID('dbo.usp_UrunAra')             IS NOT NULL DROP PROCEDURE dbo.usp_UrunAra;
IF OBJECT_ID('dbo.usp_SatisRaporu')         IS NOT NULL DROP PROCEDURE dbo.usp_SatisRaporu;

IF OBJECT_ID('dbo.vw_KritikStok')           IS NOT NULL DROP VIEW dbo.vw_KritikStok;
IF OBJECT_ID('dbo.vw_KampanyaliUrunler')    IS NOT NULL DROP VIEW dbo.vw_KampanyaliUrunler;
-- Onceki sade surumde vardi, artik kullanilmiyor
IF OBJECT_ID('dbo.fn_TelefonListesi')       IS NOT NULL DROP FUNCTION dbo.fn_TelefonListesi;

-- Email icin filtreli UNIQUE index yerinde degilse yeniden olusturulur
IF EXISTS (SELECT * FROM sys.indexes WHERE name = 'IX_Musteri_Email')
    DROP INDEX IX_Musteri_Email ON dbo.Musteri;
IF NOT EXISTS (SELECT * FROM sys.indexes WHERE name = 'UX_Musteri_Email')
    CREATE UNIQUE NONCLUSTERED INDEX UX_Musteri_Email ON dbo.Musteri (Email) WHERE Email IS NOT NULL;
GO
