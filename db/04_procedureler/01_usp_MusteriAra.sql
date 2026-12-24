-- 01_usp_MusteriAra.sql : R1 Musteri arama (ada, soyada ya da ikisine gore)
-- Bos birakilan parametre filtrelenmez: ISNULL ile '' olur ve LIKE '%' herkesi getirir.
-- Ornek: EXEC usp_MusteriAra 'Ay'          -> Ayse, Ayten
--        EXEC usp_MusteriAra @Soyad = 'Ka' -> Mehmet Kaya
CREATE PROCEDURE dbo.usp_MusteriAra
    @Ad    NVARCHAR(50) = NULL,
    @Soyad NVARCHAR(50) = NULL
AS
    SET NOCOUNT ON;

    -- STRING_AGG: SUM gibi bir gruplama fonksiyonu; telefonlari virgulle birlestirir
    SELECT m.MusteriID, m.Ad, m.Soyad, m.Email, m.Il, m.Ilce,
           (SELECT STRING_AGG(t.Telefon, ', ') FROM dbo.MusteriTelefon t WHERE t.MusteriID = m.MusteriID) AS Telefonlar,
           m.KayitTarihi
    FROM dbo.Musteri m
    WHERE m.Ad    LIKE ISNULL(@Ad, '')    + '%'
      AND m.Soyad LIKE ISNULL(@Soyad, '') + '%'
    ORDER BY m.Ad, m.Soyad, m.MusteriID;
GO
