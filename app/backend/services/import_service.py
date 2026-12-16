# CSV dosyasini okur ve satirlari kontrol eder. Veritabanina YAZMAZ; yazma isini router yapar.
import csv
from io import StringIO

from pydantic import ValidationError

from repositories import brand_repository, category_repository, customer_repository
from schemas.customers import CustomerIn
from schemas.products import ProductIn

CUSTOMER_HEADERS = ["Ad", "Soyad", "Email", "Il", "Ilce", "Telefonlar"]
PRODUCT_HEADERS = ["KategoriAdi", "MarkaAdi", "UrunAdi", "Fiyat", "StokAdedi", "GarantiSuresi"]


def read_csv(content: bytes, headers: list[str]) -> list[dict]:
    """CSV'yi sozluk listesine cevirir: [{"Ad": "Ayse", "Soyad": "Yilmaz", ...}, ...]
    Dosya okunamazsa ya da basliklar yanlissa ValueError firlatir."""
    try:
        text = content.decode("utf-8-sig")  # -sig: Excel'in dosya basina koydugu BOM isaretini atlar
    except UnicodeDecodeError:
        raise ValueError("Dosya UTF-8 olarak kaydedilmeli.")

    reader = csv.DictReader(StringIO(text), delimiter=";")
    if reader.fieldnames != headers:
        raise ValueError("Başlık satırı şöyle olmalı: " + ";".join(headers))
    return list(reader)


def error_text(error: ValidationError) -> str:
    """Pydantic'in Ingilizce hatasini kisa Turkce mesaja cevirir: 'Fiyat geçersiz veya boş.'"""
    fields = []
    for item in error.errors():
        field = str(item["loc"][0])
        if field not in fields:
            fields.append(field)
    return ", ".join(fields) + " geçersiz veya boş."


def check_customers(connection, rows: list[dict]):
    """Musteri satirlarini kontrol eder. (gecerli musteriler, hatalar) dondurur."""
    customers, errors = [], []
    used_emails, used_phones = set(), set()  # dosyanin icindeki tekrarlari yakalamak icin

    for line, row in enumerate(rows, start=2):  # 1. satir baslik, veriler 2'den baslar
        try:
            phones = (row["Telefonlar"] or "").replace(",", "|").split("|")
            customer = CustomerIn(
                Ad=row["Ad"], Soyad=row["Soyad"], Email=row["Email"] or None,
                Il=row["Il"], Ilce=row["Ilce"],
                Telefonlar=[phone for phone in phones if phone.strip()],
            )
        except ValidationError as error:
            errors.append({"Satir": line, "Mesaj": error_text(error)})
            continue

        # E-posta dosyada ya da veritabaninda tekrar ediyor mu?
        if customer.Email:
            email = customer.Email.lower()
            if email in used_emails or customer_repository.get_customer_by_email(connection, email):
                errors.append({"Satir": line, "Mesaj": f"{customer.Email} zaten kayıtlı."})
            used_emails.add(email)

        # Telefon dosyada ya da veritabaninda tekrar ediyor mu?
        for phone in customer.Telefonlar:
            if phone in used_phones or customer_repository.get_phone_owner(connection, phone):
                errors.append({"Satir": line, "Mesaj": f"{phone} zaten kayıtlı."})
            used_phones.add(phone)

        customers.append(customer)

    return customers, errors


def check_products(connection, rows: list[dict]):
    """Urun satirlarini kontrol eder. (gecerli urunler, hatalar) dondurur."""
    products, errors = [], []

    for line, row in enumerate(rows, start=2):
        # Dosyada kategori ve marka ADI var; veritabanindan ID'leri bulunur
        category = category_repository.get_category_by_name(connection, row["KategoriAdi"])
        brand = brand_repository.get_brand_by_name(connection, row["MarkaAdi"])
        if category is None:
            errors.append({"Satir": line, "Mesaj": f"Kategori bulunamadı: {row['KategoriAdi']}"})
        if brand is None:
            errors.append({"Satir": line, "Mesaj": f"Marka bulunamadı: {row['MarkaAdi']}"})
        if category is None or brand is None:
            continue

        try:
            products.append(ProductIn(
                KategoriID=category.KategoriID, MarkaID=brand.MarkaID, UrunAdi=row["UrunAdi"],
                Fiyat=row["Fiyat"], StokAdedi=row["StokAdedi"], GarantiSuresi=row["GarantiSuresi"],
            ))
        except ValidationError as error:
            errors.append({"Satir": line, "Mesaj": error_text(error)})

    return products, errors
