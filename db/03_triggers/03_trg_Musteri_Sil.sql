-- 03_trg_Musteri_Sil.sql : INSTEAD OF DELETE (cekirdek trigger)
-- Satisi olan musteri silinemez (50002). Digerleri telefonlariyla birlikte (STRING_AGG) arsive yazilir,
-- MusteriTelefon satirlari silinir, sonra musteri silinir.
CREATE OR ALTER TRIGGER dbo.trg_Musteri_Sil
ON dbo.Musteri
INSTEAD OF DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Satis s JOIN deleted d ON d.MusteriID = s.MusteriID)
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 50002, N'Satışı olan müşteri silinemez.', 1;
    END;

    INSERT INTO dbo.SilinmisMusteriKayitlari
        (MusteriID, Ad, Soyad, Telefonlar, Email, Il, Ilce, KayitTarihi, SilenKullanici)
    SELECT d.MusteriID, d.Ad, d.Soyad,
           (SELECT STRING_AGG(t.Telefon, ', ') FROM dbo.MusteriTelefon t WHERE t.MusteriID = d.MusteriID),
           d.Email, d.Il, d.Ilce, d.KayitTarihi,
           COALESCE(CONVERT(NVARCHAR(128), SESSION_CONTEXT(N'KullaniciAdi')), SUSER_SNAME())
    FROM deleted d;

    DELETE t
    FROM dbo.MusteriTelefon t
    JOIN deleted d ON d.MusteriID = t.MusteriID;

    DELETE m
    FROM dbo.Musteri m
    JOIN deleted d ON d.MusteriID = m.MusteriID;
END
GO