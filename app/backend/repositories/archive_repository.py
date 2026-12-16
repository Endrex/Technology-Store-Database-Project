# Silme arsivi ile ilgili SQL sorgulari.

def set_deleting_user(connection, username: str):
    """Silen kullanicinin adini SQL Server'a bildirir.
    Silme trigger'lari bu adi okuyup arsivdeki SilenKullanici sutununa yazar."""
    cursor = connection.cursor()
    cursor.execute("EXEC sp_set_session_context N'KullaniciAdi', ?", username)
