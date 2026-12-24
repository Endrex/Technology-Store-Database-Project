-- 02_usp_UrunAra.sql : R2 Urun arama (ada, kategoriye, markaya gore)
-- Bos birakilan parametre filtrelenmez: ISNULL(@MarkaID, u.MarkaID) sutunu kendisiyle karsilastirir.
-- Ornek: EXEC usp_UrunAra 'Galaxy'
CREATE PROCEDURE dbo.usp_UrunAra
    @UrunAdi    NVARCHAR(100) = NULL,
    @KategoriID INT           = NULL,
    @MarkaID    INT           = NULL
AS
    SET NOCOUNT ON;

    SELECT u.UrunID, u.UrunAdi,
           k.KategoriAdi AS Kategori,
           m.MarkaAdi    AS Marka,
           u.Fiyat, u.StokAdedi, u.GarantiSuresi
    FROM dbo.Urun u
    INNER JOIN dbo.Kategori k ON k.KategoriID = u.KategoriID
    INNER JOIN dbo.Marka    m ON m.MarkaID    = u.MarkaID
    WHERE u.UrunAdi LIKE ISNULL(@UrunAdi, '') + '%'
      AND u.KategoriID = ISNULL(@KategoriID, u.KategoriID)
      AND u.MarkaID    = ISNULL(@MarkaID, u.MarkaID)
    ORDER BY k.KategoriAdi, m.MarkaAdi, u.UrunAdi, u.UrunID;
GO
