# Urun tablosuna giden SQL sorgulari.

def search_products(connection, name: str | None, category_id: int | None, brand_id: int | None):
    """Urunleri usp_UrunAra procedure'u ile arar. None olan parametre filtrelenmez."""
    cursor = connection.cursor()
    cursor.execute(
        "EXEC dbo.usp_UrunAra @UrunAdi = ?, @KategoriID = ?, @MarkaID = ?",
        name, category_id, brand_id,
    )
    return cursor.fetchall()


def get_product_by_id(connection, product_id: int):
    """UrunID'ye gore tek urunu kategori ve marka adiyla getirir. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT u.UrunID, u.UrunAdi, u.KategoriID, k.KategoriAdi, u.MarkaID, m.MarkaAdi,
               u.Fiyat, u.StokAdedi, u.GarantiSuresi, u.EklenmeTarihi
        FROM dbo.Urun AS u
        JOIN dbo.Kategori AS k ON k.KategoriID = u.KategoriID
        JOIN dbo.Marka AS m ON m.MarkaID = u.MarkaID
        WHERE u.UrunID = ?
        """,
        product_id,
    )
    return cursor.fetchone()


def create_product(connection, category_id: int, brand_id: int, name: str,
                   price, stock: int, warranty: int) -> int:
    """Yeni urun ekler, yeni UrunID'yi dondurur."""
    cursor = connection.cursor()
    cursor.execute(
        """
        INSERT INTO dbo.Urun (KategoriID, MarkaID, UrunAdi, Fiyat, StokAdedi, GarantiSuresi)
        OUTPUT INSERTED.UrunID
        VALUES (?, ?, ?, ?, ?, ?)
        """,
        category_id, brand_id, name, price, stock, warranty,
    )
    return cursor.fetchone()[0]


def update_product(connection, product_id: int, category_id: int, brand_id: int, name: str,
                   price, stock: int, warranty: int):
    """Urunun bilgilerini gunceller."""
    cursor = connection.cursor()
    cursor.execute(
        """
        UPDATE dbo.Urun
        SET KategoriID = ?, MarkaID = ?, UrunAdi = ?, Fiyat = ?, StokAdedi = ?, GarantiSuresi = ?
        WHERE UrunID = ?
        """,
        category_id, brand_id, name, price, stock, warranty, product_id,
    )


def count_sales(connection, product_id: int) -> int:
    """Bu urun kac satis satirinda geciyor?"""
    cursor = connection.cursor()
    cursor.execute("SELECT COUNT(*) FROM dbo.SatisDetay WHERE UrunID = ?", product_id)
    return cursor.fetchone()[0]


def delete_product(connection, product_id: int):
    """Urunu siler. Arsive yazma isini trg_Urun_Sil trigger'i yapar."""
    cursor = connection.cursor()
    cursor.execute("DELETE FROM dbo.Urun WHERE UrunID = ?", product_id)
