# Marka tablosuna giden SQL sorgulari.

def list_brands(connection):
    """Tum markalari ada gore sirali getirir."""
    cursor = connection.cursor()
    cursor.execute("SELECT MarkaID, MarkaAdi FROM dbo.Marka ORDER BY MarkaAdi")
    return cursor.fetchall()


def get_brand_by_id(connection, brand_id: int):
    """MarkaID'ye gore tek marka getirir. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute("SELECT MarkaID, MarkaAdi FROM dbo.Marka WHERE MarkaID = ?", brand_id)
    return cursor.fetchone()


def get_brand_by_name(connection, name: str):
    """Ada gore tek marka getirir (ayni ad var mi kontrolu icin). Yoksa None."""
    cursor = connection.cursor()
    cursor.execute("SELECT MarkaID, MarkaAdi FROM dbo.Marka WHERE MarkaAdi = ?", name)
    return cursor.fetchone()


def create_brand(connection, name: str) -> int:
    """Yeni marka ekler, yeni MarkaID'yi dondurur."""
    cursor = connection.cursor()
    cursor.execute(
        "INSERT INTO dbo.Marka (MarkaAdi) OUTPUT INSERTED.MarkaID VALUES (?)",
        name,
    )
    return cursor.fetchone()[0]


def update_brand(connection, brand_id: int, name: str):
    """Markanin adini gunceller."""
    cursor = connection.cursor()
    cursor.execute("UPDATE dbo.Marka SET MarkaAdi = ? WHERE MarkaID = ?", name, brand_id)


def delete_brand(connection, brand_id: int):
    """Markayi siler."""
    cursor = connection.cursor()
    cursor.execute("DELETE FROM dbo.Marka WHERE MarkaID = ?", brand_id)


def count_products(connection, brand_id: int) -> int:
    """Bu markada kac urun var?"""
    cursor = connection.cursor()
    cursor.execute("SELECT COUNT(*) FROM dbo.Urun WHERE MarkaID = ?", brand_id)
    return cursor.fetchone()[0]
