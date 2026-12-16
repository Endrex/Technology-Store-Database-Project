# Yedekleme SQL komutlari. BACKUP ve RESTORE transaction icinde calismaz;
# bu yuzden burada autocommit acik olan master baglantisi kullanilir.
from config import DB_NAME
from database import open_master_connection


def run(cursor, sql: str, *params):
    """Komutu calistirir ve bitmesini bekler. BACKUP/RESTORE ilerleme mesajlari gonderir;
    mesajlar sonuna kadar okunmazsa islem yarida kalabilir."""
    cursor.execute(sql, *params)
    while cursor.nextset():
        pass


def backup_database(path: str) -> None:
    """Veritabaninin tam yedegini verilen dosyaya yazar."""
    connection = open_master_connection()
    try:
        run(connection.cursor(), f"BACKUP DATABASE [{DB_NAME}] TO DISK = ? WITH INIT", path)
    finally:
        connection.close()


def restore_database(path: str) -> None:
    """Veritabanini verilen yedekteki haline dondurur."""
    connection = open_master_connection()
    cursor = connection.cursor()
    try:
        # Veritabanini kullanan diger baglantilari kapat; yoksa RESTORE calismaz
        run(cursor, f"ALTER DATABASE [{DB_NAME}] SET SINGLE_USER WITH ROLLBACK IMMEDIATE")
        try:
            run(cursor, f"RESTORE DATABASE [{DB_NAME}] FROM DISK = ? WITH REPLACE", path)
        finally:
            # RESTORE hata verse bile veritabanini yeniden herkese ac
            run(cursor, f"ALTER DATABASE [{DB_NAME}] SET MULTI_USER")
    finally:
        connection.close()
