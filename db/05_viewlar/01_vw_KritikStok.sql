-- 01_vw_KritikStok.sql : R4 Stogu 5 ve altinda olan urunler
-- View'da ORDER BY olmaz; siralamayi kullanan sorgu yapar.
CREATE OR ALTER VIEW dbo.vw_KritikStok
AS
SELECT u.UrunAdi,
       k.KategoriAdi AS Kategori,
       m.MarkaAdi    AS Marka,
       u.StokAdedi
FROM dbo.Urun u
JOIN dbo.Kategori k ON k.KategoriID = u.KategoriID
JOIN dbo.Marka    m ON m.MarkaID    = u.MarkaID
WHERE u.StokAdedi <= 5;
GO
