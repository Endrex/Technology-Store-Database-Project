-- 02_indexler.sql : FK ve arama sutunlarina elle acilan index'ler (Dokuman 6.3)
-- PRIMARY KEY ve UNIQUE kisitlari kendi index'ini acar; SQL Server FK sutunlarina otomatik index acmaz.
-- PK'nin ilk sutunu olan FK'ler (SatisDetay.SatisID, MusteriTelefon.MusteriID, UrunKampanya.UrunID)
-- zaten PK index'iyle karsilandigi icin burada yoktur.

-- Kullanici
CREATE NONCLUSTERED INDEX IX_Kullanici_RolID ON dbo.Kullanici (RolID);
GO

-- Urun
CREATE NONCLUSTERED INDEX IX_Urun_KategoriID ON dbo.Urun (KategoriID);
GO
CREATE NONCLUSTERED INDEX IX_Urun_MarkaID ON dbo.Urun (MarkaID);
GO
CREATE NONCLUSTERED INDEX IX_Urun_UrunAdi ON dbo.Urun (UrunAdi);   -- usp_UrunAra
GO

-- Musteri
CREATE NONCLUSTERED INDEX IX_Musteri_Ad_Soyad ON dbo.Musteri (Ad, Soyad);   -- usp_MusteriAra
GO
-- Email tekilligi: UNIQUE kisiti tek NULL'a izin verdigi icin filtreli UNIQUE index kullanilir.
-- Birden cok musterinin Email'i NULL olabilir, dolu Email'ler tekrar edemez.
CREATE UNIQUE NONCLUSTERED INDEX UX_Musteri_Email ON dbo.Musteri (Email) WHERE Email IS NOT NULL;
GO

-- MusteriTelefon
-- Bir telefon yalnizca bir musteride olabilir (PK yalnizca ayni musteriye tekrari engeller).
CREATE UNIQUE NONCLUSTERED INDEX UX_MusteriTelefon_Telefon ON dbo.MusteriTelefon (Telefon);
GO

-- Satis
CREATE NONCLUSTERED INDEX IX_Satis_MusteriID ON dbo.Satis (MusteriID);
GO
CREATE NONCLUSTERED INDEX IX_Satis_KullaniciID ON dbo.Satis (KullaniciID);
GO
CREATE NONCLUSTERED INDEX IX_Satis_SatisTarihi ON dbo.Satis (SatisTarihi);   -- tarih aralikli rapor
GO

-- SatisDetay
CREATE NONCLUSTERED INDEX IX_SatisDetay_UrunID ON dbo.SatisDetay (UrunID);   -- urunun satislari, trg_Urun_Sil kontrolu
GO

-- UrunKampanya
CREATE NONCLUSTERED INDEX IX_UrunKampanya_KampanyaID ON dbo.UrunKampanya (KampanyaID);   -- kampanyadaki urunler
GO
