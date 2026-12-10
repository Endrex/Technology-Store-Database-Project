"""
create_admin.py
Veritabanina bcrypt hash'li bir kullanici ekler (varsayilan rol: Admin).
Sifre koda yazilmaz, calisirken sorulur ve ekranda gorunmez.

Calistirma (proje ana klasorunde):  python scripts/create_admin.py
"""
import sys
from getpass import getpass
from pathlib import Path

# Backend dosyalarini (config, database, security...) import edebilmek icin
# app/backend klasorunu Python'un arama yoluna ekle
BACKEND_DIR = Path(__file__).resolve().parent.parent / "app" / "backend"
sys.path.insert(0, str(BACKEND_DIR))

from database import open_connection          # noqa: E402
from repositories import user_repository      # noqa: E402
from security import hash_password            # noqa: E402

MIN_PASSWORD_LENGTH = 8
MAX_PASSWORD_BYTES = 72  # bcrypt 72 bayttan sonrasini kullanmaz


def ask(prompt: str, default: str = "") -> str:
    """Kullanicidan bos olmayan bir deger ister; Enter'a basilirsa varsayilani alir."""
    while True:
        value = input(f"{prompt}{f' [{default}]' if default else ''}: ").strip() or default
        if value:
            return value
        print("  Bos birakilamaz.")


def ask_password() -> str:
    """Sifreyi iki kez sorar; kurallara uymuyorsa yeniden ister."""
    while True:
        password = getpass("Sifre: ")
        if len(password) < MIN_PASSWORD_LENGTH:
            print(f"  Sifre en az {MIN_PASSWORD_LENGTH} karakter olmali.")
            continue
        if len(password.encode("utf-8")) > MAX_PASSWORD_BYTES:
            print(f"  Sifre en fazla {MAX_PASSWORD_BYTES} bayt olabilir.")
            continue
        if getpass("Sifre (tekrar): ") != password:
            print("  Sifreler ayni degil.")
            continue
        return password


def main():
    print("Yeni kullanici olusturma\n")
    username = ask("Kullanici adi", "admin")
    full_name = ask("Ad Soyad", "Sistem Yoneticisi")
    role_name = ask("Rol (Admin / Calisan / Goruntuleyici)", "Admin")
    password = ask_password()

    connection = open_connection()
    try:
        role_id = user_repository.get_role_id(connection, role_name)
        if role_id is None:
            print(f"\nHATA: '{role_name}' adinda bir rol yok.")
            sys.exit(1)

        if user_repository.get_user_by_username(connection, username) is not None:
            print(f"\nHATA: '{username}' kullanici adi zaten kayitli.")
            sys.exit(1)

        new_id = user_repository.create_user(
            connection, role_id, username, hash_password(password), full_name
        )
        connection.commit()
        print(f"\nTamam: '{username}' ({role_name}) eklendi. KullaniciID = {new_id}")
    except Exception:
        connection.rollback()
        raise
    finally:
        connection.close()


if __name__ == "__main__":
    main()
