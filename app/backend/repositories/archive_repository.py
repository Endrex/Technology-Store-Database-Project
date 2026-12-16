# Silme arsivi ile ilgili SQL sorgulari.

def set_deleting_user(connection, username: str):
    """Silen kullanicinin adini SQL Server'a bildirir.
    Silme trigger'lari bu adi okuyup arsivdeki SilenKullanici sutununa yazar."""
    cursor = connection.cursor()
    cursor.execute("EXEC sp_set_session_context N'KullaniciAdi', ?", username)


def list_deleted_products(connection):
    """Silinen urunleri getirir, en son silinen en ustte.
    LEFT JOIN: kategori ya da marka sonradan silinmis olsa da kayit gorunsun."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT s.UrunID, s.UrunAdi, k.KategoriAdi, m.MarkaAdi, s.Fiyat, s.StokAdedi,
               s.SilinmeTarihi, s.SilenKullanici
        FROM dbo.SilinmisUrunKayitlari AS s
        LEFT JOIN dbo.Kategori AS k ON k.KategoriID = s.KategoriID
        LEFT JOIN dbo.Marka AS m ON m.MarkaID = s.MarkaID
        ORDER BY s.SilinenUrunID DESC
        """
    )
    return cursor.fetchall()


def list_deleted_customers(connection):
    """Silinen musterileri getirir, en son silinen en ustte."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT MusteriID, Ad, Soyad, Telefonlar, Email, Il, Ilce, SilinmeTarihi, SilenKullanici
        FROM dbo.SilinmisMusteriKayitlari
        ORDER BY SilinenMusteriID DESC
        """
    )
    return cursor.fetchall()
