# Silme arsivi ile ilgili SQL sorgulari.

def set_product_deleter(connection, product_id: int, username: str):
    """Trigger'in arsive yazdigi urune, silen uygulama kullanicisinin adini yazar."""
    cursor = connection.cursor()
    cursor.execute(
        "UPDATE dbo.SilinmisUrunKayitlari SET SilenKullanici = ? WHERE UrunID = ?",
        username, product_id,
    )


def set_customer_deleter(connection, customer_id: int, username: str):
    """Trigger'in arsive yazdigi musteriye, silen uygulama kullanicisinin adini yazar."""
    cursor = connection.cursor()
    cursor.execute(
        "UPDATE dbo.SilinmisMusteriKayitlari SET SilenKullanici = ? WHERE MusteriID = ?",
        username, customer_id,
    )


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
