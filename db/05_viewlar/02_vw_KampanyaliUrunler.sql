-- 02_vw_KampanyaliUrunler.sql : R5 Bugun aktif kampanyadaki urunler
-- Aktif: bugun BaslangicTarihi ile BitisTarihi arasinda (uclar dahil).
-- IndirimliFiyat = Fiyat * (100 - IndirimOrani) / 100, 2 basamaga yuvarlanir.
-- Bir urun birden cok aktif kampanyadaysa her kampanya icin ayri satir gelir
-- (satista en yuksek indirimi backend secer, K20).
CREATE OR ALTER VIEW dbo.vw_KampanyaliUrunler
AS
SELECT c.KampanyaAdi,
       u.UrunAdi,
       u.Fiyat,
       c.IndirimOrani,
       CAST(ROUND(u.Fiyat * (100 - c.IndirimOrani) / 100, 2) AS DECIMAL(10,2)) AS IndirimliFiyat,
       c.BitisTarihi
FROM dbo.Kampanya c
JOIN dbo.UrunKampanya uk ON uk.KampanyaID = c.KampanyaID
JOIN dbo.Urun u          ON u.UrunID      = uk.UrunID
WHERE CAST(SYSDATETIME() AS DATE) BETWEEN c.BaslangicTarihi AND c.BitisTarihi;
GO