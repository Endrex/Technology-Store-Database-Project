import os
from pathlib import Path

from dotenv import load_dotenv

# config.py app/backend/ icinde; iki ust klasor proje ana klasoru (.env orada)
PROJECT_DIR = Path(__file__).resolve().parents[2]
load_dotenv(PROJECT_DIR / ".env")

# Veritabani
DB_SERVER = os.getenv("DB_SERVER", "localhost")
DB_NAME = os.getenv("DB_NAME", "TeknolojiMagazasi")
DB_DRIVER = os.getenv("DB_DRIVER", "ODBC Driver 18 for SQL Server")

# Giris (JWT)
JWT_SECRET = os.getenv("JWT_SECRET")
JWT_EXPIRE_MINUTES = int(os.getenv("JWT_EXPIRE_MINUTES", "60"))

# Yedekleme
BACKUP_DIR = os.getenv("BACKUP_DIR", r"C:\ProjeYedek")

# JWT_SECRET'in varsayilani yok: yoksa uygulama hic acilmasin
if not JWT_SECRET:
    raise RuntimeError(".env dosyasinda JWT_SECRET tanimli degil.")
