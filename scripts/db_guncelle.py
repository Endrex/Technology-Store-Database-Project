"""
db_guncelle.py
Kurulu TeknolojiMagazasi veritabanindaki trigger, procedure ve view'lari
yeni (sadelestirilmis) halleriyle degistirir. TABLOLARA VE KAYITLARA DOKUNMAZ.

db_kur.py ise veritabanini silip sifirdan kurar; icindeki kayitlar korunacaksa bu betigi kullanin.

Calistirma (proje ana klasorunde):  python scripts/db_guncelle.py
"""
import sys

import pyodbc

from db_kur import DB_KLASORU, baglan, dosyayi_calistir

# Tablo (01), index (02) ve veri (06, 07) dosyalari bilerek yok
KLASORLER = ["03_triggers", "04_procedureler", "05_viewlar"]


def main():
    dosyalar = [DB_KLASORU / "guncelleme" / "eski_nesneleri_sil.sql"]
    for klasor in KLASORLER:
        dosyalar.extend(sorted((DB_KLASORU / klasor).glob("*.sql")))

    baglanti = baglan()
    imlec = baglanti.cursor()
    try:
        imlec.execute("USE TeknolojiMagazasi")
        for dosya in dosyalar:
            print(f"Calistiriliyor: {dosya.relative_to(DB_KLASORU)}")
            dosyayi_calistir(imlec, dosya)
    except pyodbc.Error as hata:
        print(f"\nHATA: {hata}\nSorunu giderip betigi yeniden calistirin; tablolardaki kayitlar yerinde.")
        sys.exit(1)
    finally:
        baglanti.close()

    print("\nTamam: veritabani guncellendi, kayitlar korundu.")


if __name__ == "__main__":
    main()
