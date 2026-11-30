-- @Ad / @Soyad bos (NULL ya da '') ise o alanda filtre yok. Eslesme ON ESLESME (LIKE 'metin%').
-- Kullanicinin yazdigi % _ [ karakterleri joker degil, duz karakter sayilir.
-- Telefonlar tek sutunda STRING_AGG ile birlestirilir.
CREATE OR ALTER PROCEDURE dbo.usp_MusteriAra
    @Ad    NVARCHAR(50) = NULL,
    @Soyad NVARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    -- Kacislanmis metin uzayabilecegi icin parametreden genis yerel degiskenler kullanilir
    DECLARE @AdKalip    NVARCHAR(200) = NULLIF(LTRIM(RTRIM(@Ad)),    N'');
    DECLARE @SoyadKalip NVARCHAR(200) = NULLIF(LTRIM(RTRIM(@Soyad)), N'');

    -- LIKE joker karakterlerini etkisizlestir ('[' once degistirilmeli)
    SET @AdKalip    = REPLACE(REPLACE(REPLACE(@AdKalip,    N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');
    SET @SoyadKalip = REPLACE(REPLACE(REPLACE(@SoyadKalip, N'[', N'[[]'), N'%', N'[%]'), N'_', N'[_]');

    SELECT m.MusteriID, m.Ad, m.Soyad, m.Email, m.Il, m.Ilce,
           (SELECT STRING_AGG(t.Telefon, ', ')
            FROM dbo.MusteriTelefon t
            WHERE t.MusteriID = m.MusteriID) AS Telefonlar,
           m.KayitTarihi
    FROM dbo.Musteri m
    WHERE (@AdKalip    IS NULL OR m.Ad    LIKE @AdKalip    + N'%')
      AND (@SoyadKalip IS NULL OR m.Soyad LIKE @SoyadKalip + N'%')
    ORDER BY m.Ad, m.Soyad, m.MusteriID
    OPTION (RECOMPILE);
END
GO