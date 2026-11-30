-- 01_usp_MusteriAra.sql : R1 Musteri arama
-- Ad / Soyad bos birakilirsa o alana gore filtrelenmez. "Ay" yazilinca "Ay" ile baslayanlar gelir.
-- Kullanici % _ [ yazarsa bunlar joker degil, normal karakter olarak aranir.
CREATE OR ALTER PROCEDURE dbo.usp_MusteriAra
    @Ad    NVARCHAR(50) = NULL,
    @Soyad NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- bosluklari kirp, bos metni NULL yap (200: asagidaki degisiklikle metin uzayabilir)
    DECLARE @AdKalip    NVARCHAR(200) = NULLIF(LTRIM(RTRIM(@Ad)),    N'');
    DECLARE @SoyadKalip NVARCHAR(200) = NULLIF(LTRIM(RTRIM(@Soyad)), N'');

    -- % _ [ karakterlerini LIKE icin normal karaktere cevir ([ once degismeli)
    SET @AdKalip    = REPLACE(REPLACE(REPLACE(@AdKalip,    N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');
    SET @SoyadKalip = REPLACE(REPLACE(REPLACE(@SoyadKalip, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');

    SELECT m.MusteriID, m.Ad, m.Soyad, m.Email, m.Il, m.Ilce,
           (SELECT STRING_AGG(t.Telefon, ', ')
            FROM dbo.MusteriTelefon t
            WHERE t.MusteriID = m.MusteriID) AS Telefonlar,   -- telefonlar tek sutunda
           m.KayitTarihi
    FROM dbo.Musteri m
    WHERE (@AdKalip    IS NULL OR m.Ad    LIKE @AdKalip    + N'%')
      AND (@SoyadKalip IS NULL OR m.Soyad LIKE @SoyadKalip + N'%')
    ORDER BY m.Ad, m.Soyad, m.MusteriID
    OPTION (RECOMPILE);   -- her aramada parametreye gore plan secilsin (index kullanilabilsin)
END
GO
