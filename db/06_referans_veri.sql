-- 06_referans_veri.sql : Uygulamanin calismasi icin zorunlu veri (3 rol ve yetkileri)
-- Admin: her sey. Calisan: silme haric. Goruntuleyici: sadece okuma.
-- Kullanici yonetimi ve yedekleme bu bitlere bagli degil, backend RolAdi = 'Admin' diye bakar.
INSERT INTO dbo.Rol (RolAdi, OkumaYetkisi, EklemeYetkisi, GuncellemeYetkisi, SilmeYetkisi)
VALUES (N'Admin',         1, 1, 1, 1),
       (N'Calisan',       1, 1, 1, 0),
       (N'Goruntuleyici', 1, 0, 0, 0);
GO
