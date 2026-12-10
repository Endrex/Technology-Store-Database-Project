# Kullanici ve Rol tablolarina giden SQL sorgulari yalnizca burada.
# Tum sorgular parametrelidir (?): kullanici girdisi SQL metnine eklenmez.

USER_SELECT = """
SELECT k.KullaniciID, k.KullaniciAdi, k.SifreHash, k.AdSoyad, k.Aktif,
       r.RolAdi, r.OkumaYetkisi, r.EklemeYetkisi, r.GuncellemeYetkisi, r.SilmeYetkisi
FROM dbo.Kullanici AS k
JOIN dbo.Rol AS r ON r.RolID = k.RolID
"""


def get_user_by_username(connection, username: str):
    """Kullanici adina gore kullaniciyi rol bilgileriyle getirir. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(USER_SELECT + "WHERE k.KullaniciAdi = ?", username)
    return cursor.fetchone()


def get_user_by_id(connection, user_id: int):
    """KullaniciID'ye gore kullaniciyi rol bilgileriyle getirir. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute(USER_SELECT + "WHERE k.KullaniciID = ?", user_id)
    return cursor.fetchone()


def get_role_id(connection, role_name: str):
    """Rol adindan RolID'yi bulur. Yoksa None."""
    cursor = connection.cursor()
    cursor.execute("SELECT RolID FROM dbo.Rol WHERE RolAdi = ?", role_name)
    row = cursor.fetchone()
    return row.RolID if row else None


def create_user(connection, role_id: int, username: str, password_hash: str, full_name: str) -> int:
    """Yeni kullanici ekler, yeni KullaniciID'yi dondurur. commit'i cagiran yapar."""
    cursor = connection.cursor()
    cursor.execute(
        """
        INSERT INTO dbo.Kullanici (RolID, KullaniciAdi, SifreHash, AdSoyad)
        OUTPUT INSERTED.KullaniciID
        VALUES (?, ?, ?, ?)
        """,
        role_id, username, password_hash, full_name,
    )
    return cursor.fetchone()[0]
