-- 06_MusteriTelefon.sql : Cok degerli nitelik Telefon (K17)
-- FK NO ACTION: trg_Musteri_Sil musteriyi silmeden once bu satirlari temizler.
CREATE TABLE dbo.MusteriTelefon (
    MusteriID INT         NOT NULL,
    Telefon   VARCHAR(20) NOT NULL,
    CONSTRAINT PK_MusteriTelefon         PRIMARY KEY (MusteriID, Telefon),
    CONSTRAINT FK_MusteriTelefon_Musteri FOREIGN KEY (MusteriID) REFERENCES dbo.Musteri(MusteriID)
);
GO
