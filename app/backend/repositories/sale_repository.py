# Satis ve SatisDetay tablolarina giden SQL sorgulari.

def get_best_discount(connection, product_id: int):
    """Urunun bugun aktif kampanyalarindaki en yuksek indirim orani. Kampanya yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT MAX(k.IndirimOrani)
        FROM dbo.UrunKampanya AS uk
        JOIN dbo.Kampanya AS k ON k.KampanyaID = uk.KampanyaID
        WHERE uk.UrunID = ?
          AND CAST(GETDATE() AS DATE) BETWEEN k.BaslangicTarihi AND k.BitisTarihi
        """,
        product_id,
    )
    return cursor.fetchone()[0]


def list_discounts(connection):
    """Bugun indirimde olan urunler: fiyati ve en yuksek indirim orani (sepette gostermek icin)."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT u.UrunID, u.Fiyat, MAX(k.IndirimOrani) AS IndirimOrani
        FROM dbo.Urun AS u
        JOIN dbo.UrunKampanya AS uk ON uk.UrunID = u.UrunID
        JOIN dbo.Kampanya AS k ON k.KampanyaID = uk.KampanyaID
        WHERE CAST(GETDATE() AS DATE) BETWEEN k.BaslangicTarihi AND k.BitisTarihi
        GROUP BY u.UrunID, u.Fiyat
        """
    )
    return cursor.fetchall()


def create_sale(connection, customer_id: int, user_id: int, payment_type: str) -> int:
    """Satis basligini ekler, yeni SatisID'yi dondurur. ToplamTutar'i trigger yazar."""
    cursor = connection.cursor()
    cursor.execute(
        """
        INSERT INTO dbo.Satis (MusteriID, KullaniciID, OdemeTipi)
        OUTPUT INSERTED.SatisID
        VALUES (?, ?, ?)
        """,
        customer_id, user_id, payment_type,
    )
    return cursor.fetchone()[0]


def add_sale_line(connection, sale_id: int, product_id: int, quantity: int, unit_price):
    """Satisa bir urun satiri ekler. trg_SatisDetay_Ekle stogu dusurur ve toplami gunceller."""
    cursor = connection.cursor()
    cursor.execute(
        "INSERT INTO dbo.SatisDetay (SatisID, UrunID, Adet, BirimFiyat) VALUES (?, ?, ?, ?)",
        sale_id, product_id, quantity, unit_price,
    )


def update_sale_line(connection, sale_id: int, product_id: int, quantity: int):
    """Satirin adedini degistirir. trg_SatisDetay_Guncelle stogu ve toplami duzeltir."""
    cursor = connection.cursor()
    cursor.execute(
        "UPDATE dbo.SatisDetay SET Adet = ? WHERE SatisID = ? AND UrunID = ?",
        quantity, sale_id, product_id,
    )


def delete_sale_line(connection, sale_id: int, product_id: int):
    """Urunu satistan cikarir. trg_SatisDetay_Sil adedi stoga geri ekler, toplami duzeltir."""
    cursor = connection.cursor()
    cursor.execute(
        "DELETE FROM dbo.SatisDetay WHERE SatisID = ? AND UrunID = ?",
        sale_id, product_id,
    )


def search_sales(connection, start_date, end_date, customer_name: str | None):
    """Satislari usp_SatisRaporu procedure'u ile listeler. None olan parametre filtrelenmez."""
    cursor = connection.cursor()
    cursor.execute(
        "EXEC dbo.usp_SatisRaporu @BaslangicTarihi = ?, @BitisTarihi = ?, @MusteriAdi = ?",
        start_date, end_date, customer_name,
    )
    return cursor.fetchall()


def get_sale_by_id(connection, sale_id: int):
    """Satis basligini musteri ve satici adiyla getirir. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT s.SatisID, s.SatisTarihi, s.MusteriID, m.Ad + N' ' + m.Soyad AS Musteri,
               k.AdSoyad AS Satici, s.OdemeTipi, s.ToplamTutar
        FROM dbo.Satis AS s
        JOIN dbo.Musteri AS m ON m.MusteriID = s.MusteriID
        JOIN dbo.Kullanici AS k ON k.KullaniciID = s.KullaniciID
        WHERE s.SatisID = ?
        """,
        sale_id,
    )
    return cursor.fetchone()


def list_sale_lines(connection, sale_id: int):
    """Satistaki urun satirlarini getirir."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT d.UrunID, u.UrunAdi, d.Adet, d.BirimFiyat, d.Adet * d.BirimFiyat AS SatirTutari
        FROM dbo.SatisDetay AS d
        JOIN dbo.Urun AS u ON u.UrunID = d.UrunID
        WHERE d.SatisID = ?
        ORDER BY u.UrunAdi
        """,
        sale_id,
    )
    return cursor.fetchall()
