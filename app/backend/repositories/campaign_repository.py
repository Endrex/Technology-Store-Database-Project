# Kampanya ve UrunKampanya tablolarina giden SQL sorgulari.

def list_campaigns(connection):
    """Tum kampanyalari, en yeni baslayan en ustte olacak sekilde getirir."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT KampanyaID, KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi
        FROM dbo.Kampanya
        ORDER BY BaslangicTarihi DESC, KampanyaID DESC
        """
    )
    return cursor.fetchall()


def get_campaign_by_id(connection, campaign_id: int):
    """KampanyaID'ye gore tek kampanya getirir (urunler haric). Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT KampanyaID, KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi
        FROM dbo.Kampanya
        WHERE KampanyaID = ?
        """,
        campaign_id,
    )
    return cursor.fetchone()


def create_campaign(connection, name: str, discount, start_date, end_date) -> int:
    """Yeni kampanya ekler, yeni KampanyaID'yi dondurur."""
    cursor = connection.cursor()
    cursor.execute(
        """
        INSERT INTO dbo.Kampanya (KampanyaAdi, IndirimOrani, BaslangicTarihi, BitisTarihi)
        OUTPUT INSERTED.KampanyaID
        VALUES (?, ?, ?, ?)
        """,
        name, discount, start_date, end_date,
    )
    return cursor.fetchone()[0]


def update_campaign(connection, campaign_id: int, name: str, discount, start_date, end_date):
    """Kampanyanin bilgilerini gunceller."""
    cursor = connection.cursor()
    cursor.execute(
        """
        UPDATE dbo.Kampanya
        SET KampanyaAdi = ?, IndirimOrani = ?, BaslangicTarihi = ?, BitisTarihi = ?
        WHERE KampanyaID = ?
        """,
        name, discount, start_date, end_date, campaign_id,
    )


def delete_campaign(connection, campaign_id: int):
    """Once kampanyanin urun baglantilarini, sonra kampanyayi siler. Urunler silinmez."""
    cursor = connection.cursor()
    cursor.execute("DELETE FROM dbo.UrunKampanya WHERE KampanyaID = ?", campaign_id)
    cursor.execute("DELETE FROM dbo.Kampanya WHERE KampanyaID = ?", campaign_id)


# Kampanyadaki urunler (UrunKampanya ara tablosu)

def list_campaign_products(connection, campaign_id: int):
    """Kampanyadaki urunleri getirir."""
    cursor = connection.cursor()
    cursor.execute(
        """
        SELECT u.UrunID, u.UrunAdi, u.Fiyat
        FROM dbo.UrunKampanya AS uk
        JOIN dbo.Urun AS u ON u.UrunID = uk.UrunID
        WHERE uk.KampanyaID = ?
        ORDER BY u.UrunAdi
        """,
        campaign_id,
    )
    return cursor.fetchall()


def is_product_in_campaign(connection, campaign_id: int, product_id: int) -> bool:
    """Urun bu kampanyada var mi?"""
    cursor = connection.cursor()
    cursor.execute(
        "SELECT COUNT(*) FROM dbo.UrunKampanya WHERE KampanyaID = ? AND UrunID = ?",
        campaign_id, product_id,
    )
    return cursor.fetchone()[0] > 0


def add_product(connection, campaign_id: int, product_id: int):
    """Urunu kampanyaya ekler."""
    cursor = connection.cursor()
    cursor.execute(
        "INSERT INTO dbo.UrunKampanya (UrunID, KampanyaID) VALUES (?, ?)",
        product_id, campaign_id,
    )


def remove_product(connection, campaign_id: int, product_id: int):
    """Urunu kampanyadan cikarir."""
    cursor = connection.cursor()
    cursor.execute(
        "DELETE FROM dbo.UrunKampanya WHERE KampanyaID = ? AND UrunID = ?",
        campaign_id, product_id,
    )
