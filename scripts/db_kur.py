import os
import re
import sys
from pathlib import Path

import pyodbc
from dotenv import load_dotenv

"""
db_kur.py
db/ klasorundeki SQL dosyalarini numara sirasiyla calistirarak
TeknolojiMagazasi veritabanini sifirdan kurar.

Calistirma (proje ana klasorunde):  python scripts/db_kur.py
"""

PROJE_KLASORU = Path(__file__).resolve().parent.parent
DB_KLASORU = PROJE_KLASORU / "db"

GO_KALIBI = re.compile(r"^\s*GO\s*$", re.IGNORECASE | re.MULTILINE) # Satirda sadece "GO" yaziyorsa o satiri bulan kalip (buyuk/kucuk harf fark etmez)

def baglan():
    """.env'deki sunucuya Windows hesabiyla baglanir."""
    load_dotenv(PROJE_KLASORU / ".env")
    sunucu = os.getenv("DB_SERVER", "localhost")

    baglanti_metni = (
        "DRIVER={ODBC Driver 18 for SQL Server};"
        f"SERVER={sunucu};"
        "DATABASE=master;"
        "Trusted_Connection=yes;"
        "TrustServerCertificate=yes;"
    )
    # autocommit=True: CREATE/DROP DATABASE bir transaction icinde calismaz
    return pyodbc.connect(baglanti_metni, autocommit=True)


def sql_dosyalarini_bul():
    """db/ altindaki numarali dosya ve klasorleri sirasiyla listeler."""
    dosyalar = []
    for oge in sorted(DB_KLASORU.iterdir()):
        # Adi iki rakamla baslamayanlari (orn. testler/) atla
        if not oge.name[:2].isdigit():
            continue
        if oge.is_dir():
            # Klasorse icindeki .sql dosyalarini kendi sirasiyla ekle
            dosyalar.extend(sorted(oge.glob("*.sql")))
        elif oge.suffix == ".sql":
            dosyalar.append(oge)
    return dosyalar


def dosyayi_calistir(imlec, dosya):
    """Dosyayi GO satirlarindan bolup her parcayi ayri calistirir."""
    metin = dosya.read_text(encoding="utf-8-sig")
    for parca in GO_KALIBI.split(metin):
        if not parca.strip():
            continue          # bos parcalari atla
        imlec.execute(parca)
        # Parcadaki tum komutlarin sonucunu tuket; boylece
        # ortadaki bir komut hata verirse de yakalariz
        while imlec.nextset():
            pass
        

def main():
    dosyalar = sql_dosyalarini_bul()
    baglanti = baglan()
    imlec = baglanti.cursor()

    for dosya in dosyalar:
        ad = dosya.relative_to(DB_KLASORU)
        print(f"Calistiriliyor: {ad}")
        try:
            dosyayi_calistir(imlec, dosya)
        except pyodbc.Error as hata:
            print(f"\nHATA - {ad}:\n{hata}")
            baglanti.close()
            sys.exit(1)

    baglanti.close()
    print(f"\nTamam: {len(dosyalar)} dosya calistirildi, veritabani kuruldu.")


if __name__ == "__main__":
    main()