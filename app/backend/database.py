import pyodbc

from config import DB_DRIVER, DB_NAME, DB_SERVER

CONNECTION_STRING = (
    f"DRIVER={{{DB_DRIVER}}};"
    f"SERVER={DB_SERVER};"
    f"DATABASE={DB_NAME};"
    "Trusted_Connection=yes;"
    "TrustServerCertificate=yes;"
)


def open_connection():
    """Veritabanina yeni bir baglanti acar. autocommit kapali: commit'i biz yapariz."""
    return pyodbc.connect(CONNECTION_STRING, autocommit=False)


def open_master_connection():
    """Yedekleme icin master veritabanina baglanir. autocommit acik: BACKUP ve RESTORE transaction istemez."""
    master_string = CONNECTION_STRING.replace(f"DATABASE={DB_NAME};", "DATABASE=master;")
    return pyodbc.connect(master_string, autocommit=True)


def get_db():
    """FastAPI bagimliligi: her istege bir baglanti verir, istek bitince kapatir."""
    connection = open_connection()
    try:
        yield connection
    finally:
        connection.close()
