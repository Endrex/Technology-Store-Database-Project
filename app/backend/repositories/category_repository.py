# Kategori tablosuna giden SQL sorgulari.

def list_categories(connection):
    """Tum kategorileri ada gore sirali getirir."""
    cursor = connection.cursor()
    cursor.execute("SELECT KategoriID, KategoriAdi, Aciklama FROM dbo.Kategori ORDER BY KategoriAdi")
    return cursor.fetchall()


def get_category_by_id(connection, category_id: int):
    """KategoriID'ye gore tek kategori getirir. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        "SELECT KategoriID, KategoriAdi, Aciklama FROM dbo.Kategori WHERE KategoriID = ?",
        category_id,
    )
    return cursor.fetchone()


def get_category_by_name(connection, name: str):
    """Ada gore tek kategori getirir (ayni ad var mi kontrolu icin). Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        "SELECT KategoriID, KategoriAdi, Aciklama FROM dbo.Kategori WHERE KategoriAdi = ?",
        name,
    )
    return cursor.fetchone()


def create_category(connection, name: str, description: str | None) -> int:
    """Yeni kategori ekler, yeni KategoriID'yi dondurur."""
    cursor = connection.cursor()
    cursor.execute(
        """
        INSERT INTO dbo.Kategori (KategoriAdi, Aciklama)
        OUTPUT INSERTED.KategoriID
        VALUES (?, ?)
        """,
        name, description,
    )
    return cursor.fetchone()[0]


def update_category(connection, category_id: int, name: str, description: str | None):
    """Kategorinin adini ve aciklamasini gunceller."""
    cursor = connection.cursor()
    cursor.execute(
        "UPDATE dbo.Kategori SET KategoriAdi = ?, Aciklama = ? WHERE KategoriID = ?",
        name, description, category_id,
    )


def delete_category(connection, category_id: int):
    """Kategoriyi siler."""
    cursor = connection.cursor()
    cursor.execute("DELETE FROM dbo.Kategori WHERE KategoriID = ?", category_id)


def count_products(connection, category_id: int) -> int:
    """Bu kategoride kac urun var?"""
    cursor = connection.cursor()
    cursor.execute("SELECT COUNT(*) FROM dbo.Urun WHERE KategoriID = ?", category_id)
    return cursor.fetchone()[0]
