-- 02_usp_UrunAra.sql : R2 Urun arama (Dokuman 8)
-- @UrunAdi bos (NULL ya da '') / @KategoriID NULL / @MarkaID NULL ise o filtre uygulanmaz.
-- UrunAdi icin ON ESLESME (LIKE 'metin%'); % _ [ duz karakter sayilir.
CREATE OR ALTER PROCEDURE dbo.usp_UrunAra
    @UrunAdi    NVARCHAR(100) = NULL,
    @KategoriID INT           = NULL,
    @MarkaID    INT           = NULL
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @AdKalip NVARCHAR(400) = NULLIF(LTRIM(RTRIM(@UrunAdi)), N'');
    SET @AdKalip = REPLACE(REPLACE(REPLACE(@AdKalip, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');

    SELECT u.UrunID, u.UrunAdi,
           k.KategoriAdi AS Kategori,
           m.MarkaAdi    AS Marka,
           u.Fiyat, u.StokAdedi, u.GarantiSuresi
    FROM dbo.Urun u
    JOIN dbo.Kategori k ON k.KategoriID = u.KategoriID
    JOIN dbo.Marka    m ON m.MarkaID    = u.MarkaID
    WHERE (@AdKalip    IS NULL OR u.UrunAdi    LIKE @AdKalip + N'%')
      AND (@KategoriID IS NULL OR u.KategoriID = @KategoriID)
      AND (@MarkaID    IS NULL OR u.MarkaID    = @MarkaID)
    ORDER BY k.KategoriAdi, m.MarkaAdi, u.UrunAdi, u.UrunID
    OPTION (RECOMPILE);
END
GO