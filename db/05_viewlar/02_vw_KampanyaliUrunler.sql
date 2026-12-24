-- 02_vw_KampanyaliUrunler.sql : R5 Bugun aktif kampanyadaki urunler
-- Aktif = bugun baslangic ile bitis tarihi arasinda (iki gun de dahil).
-- Urun birden cok aktif kampanyadaysa her kampanya icin ayri satir gelir;
-- satista en yuksek indirimi backend secer (K20).
CREATE VIEW dbo.vw_KampanyaliUrunler
AS
SELECT c.KampanyaAdi,
       u.UrunAdi,
       u.Fiyat,
       c.IndirimOrani,
       CAST(u.Fiyat * (100 - c.IndirimOrani) / 100 AS DECIMAL(10,2)) AS IndirimliFiyat,   -- kurusa yuvarlanir
       c.BitisTarihi
FROM dbo.Kampanya c
INNER JOIN dbo.UrunKampanya uk ON uk.KampanyaID = c.KampanyaID
INNER JOIN dbo.Urun u          ON u.UrunID      = uk.UrunID
WHERE CAST(GETDATE() AS DATE) BETWEEN c.BaslangicTarihi AND c.BitisTarihi;
GO
