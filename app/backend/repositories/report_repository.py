# View kullanan raporlarin SQL sorgulari.
# Diger uc rapor, kendi repository'lerindeki procedure cagrilarini kullanir.

def critical_stock(connection):
    """Stogu 5 ve altinda olan urunler (vw_KritikStok)."""
    cursor = connection.cursor()
    cursor.execute(
        "SELECT UrunAdi, Kategori, Marka, StokAdedi FROM dbo.vw_KritikStok ORDER BY StokAdedi, UrunAdi"
    )
    return cursor.fetchall()


def campaign_products(connection):
    """Bugun aktif kampanyalardaki urunler (vw_KampanyaliUrunler)."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT KampanyaAdi, UrunAdi, Fiyat, IndirimOrani, IndirimliFiyat, BitisTarihi
        FROM dbo.vw_KampanyaliUrunler
        ORDER BY KampanyaAdi, UrunAdi
        """
    )
    return cursor.fetchall()
