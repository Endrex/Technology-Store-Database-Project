-- 03_trg_Musteri_Sil.sql : INSTEAD OF DELETE
-- Satisi olan musteri silinemez. Digerleri telefonlariyla SilinmisMusteriKayitlari tablosuna yazilir, sonra silinir.
CREATE TRIGGER dbo.trg_Musteri_Sil
ON dbo.Musteri
INSTEAD OF DELETE
AS
    SET NOCOUNT ON;

    IF EXISTS (SELECT * FROM dbo.Satis WHERE MusteriID IN (SELECT MusteriID FROM deleted))
    BEGIN
        ROLLBACK;
        RAISERROR(N'Satışı olan müşteri silinemez.', 16, 1);
        RETURN;
    END

    -- 1) Silinenleri arsive yaz (SilinmeTarihi ve SilenKullanici DEFAULT ile dolar)
    --    STRING_AGG: SUM gibi bir gruplama fonksiyonu; telefonlari virgulle birlestirir
    INSERT INTO dbo.SilinmisMusteriKayitlari
        (MusteriID, Ad, Soyad, Telefonlar, Email, Il, Ilce, KayitTarihi)
    SELECT d.MusteriID, d.Ad, d.Soyad,
           (SELECT STRING_AGG(t.Telefon, ', ') FROM dbo.MusteriTelefon t WHERE t.MusteriID = d.MusteriID),
           d.Email, d.Il, d.Ilce, d.KayitTarihi
    FROM deleted d;

    -- 2) Once telefonlari, sonra musteriyi sil (FK hatasi olmasin)
    DELETE FROM dbo.MusteriTelefon WHERE MusteriID IN (SELECT MusteriID FROM deleted);
    DELETE FROM dbo.Musteri        WHERE MusteriID IN (SELECT MusteriID FROM deleted);
GO
