-- 01_vw_KritikStok.sql : R4 Kritik stok (stok <= 5)
-- Siralama view'da yapilmaz; kullanan sorgu/backend ORDER BY ekler.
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