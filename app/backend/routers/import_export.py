from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, UploadFile

from database import get_db
from dependencies import require_permission
from repositories import customer_repository, product_repository
from routers.reports import send_report
from schemas.imports import ImportResult
from services.import_service import (
    CUSTOMER_HEADERS,
    PRODUCT_HEADERS,
    check_customers,
    check_products,
    read_csv,
)

router = APIRouter(prefix="/api", tags=["Import / Export"])

MAX_FILE_SIZE = 2 * 1024 * 1024  # 2 MB


def read_upload(file: UploadFile, headers: list[str]) -> list[dict]:
    """Yuklenen dosyanin uzantisini ve boyutunu kontrol eder, satirlarini okur."""
    if not file.filename.lower().endswith(".csv"):
        raise HTTPException(status_code=422, detail="Yalnızca .csv dosyası yüklenebilir.")

    content = file.file.read()
    if len(content) > MAX_FILE_SIZE:
        raise HTTPException(status_code=422, detail="Dosya en fazla 2 MB olabilir.")

    try:
        rows = read_csv(content, headers)
    except ValueError as error:
        raise HTTPException(status_code=422, detail=str(error))
    if not rows:
        raise HTTPException(status_code=422, detail="Dosyada kayıt yok.")
    return rows


# Import: CSV -> veritabani

@router.post("/import/customers", response_model=ImportResult,
             dependencies=[Depends(require_permission("EklemeYetkisi"))])
def import_customers(file: UploadFile, connection=Depends(get_db)):
    """Musteri CSV'sini ice aktarir. Tek satir bile hataliysa hicbir kayit yazilmaz."""
    rows = read_upload(file, CUSTOMER_HEADERS)
    customers, errors = check_customers(connection, rows)
    if errors:
        return {"Eklenen": 0, "Hatalar": errors}

    for customer in customers:
        customer_id = customer_repository.create_customer(
            connection, customer.Ad, customer.Soyad, customer.Email, customer.Il, customer.Ilce,
        )
        customer_repository.replace_phones(connection, customer_id, customer.Telefonlar)
    connection.commit()  # butun satirlar tek transaction'da
    return {"Eklenen": len(customers), "Hatalar": []}


@router.post("/import/products", response_model=ImportResult,
             dependencies=[Depends(require_permission("EklemeYetkisi"))])
def import_products(file: UploadFile, connection=Depends(get_db)):
    """Urun CSV'sini ice aktarir. Tek satir bile hataliysa hicbir kayit yazilmaz."""
    rows = read_upload(file, PRODUCT_HEADERS)
    products, errors = check_products(connection, rows)
    if errors:
        return {"Eklenen": 0, "Hatalar": errors}

    for product in products:
        product_repository.create_product(
            connection, product.KategoriID, product.MarkaID, product.UrunAdi,
            product.Fiyat, product.StokAdedi, product.GarantiSuresi,
        )
    connection.commit()
    return {"Eklenen": len(products), "Hatalar": []}


# Export: veritabani -> CSV / Excel. Basliklar import ile ayni

@router.get("/export/customers", dependencies=[Depends(require_permission("OkumaYetkisi"))])
def export_customers(format: Literal["csv", "xlsx"] = "csv", connection=Depends(get_db)):
    """Butun musterileri dosya olarak indirir."""
    columns = [(name, name) for name in CUSTOMER_HEADERS]
    rows = customer_repository.search_customers(connection, None, None)
    return send_report(format, "musteriler", "Müşteriler", columns, rows)


@router.get("/export/products", dependencies=[Depends(require_permission("OkumaYetkisi"))])
def export_products(format: Literal["csv", "xlsx"] = "csv", connection=Depends(get_db)):
    """Butun urunleri dosya olarak indirir."""
    columns = [
        ("Kategori", "KategoriAdi"), ("Marka", "MarkaAdi"), ("UrunAdi", "UrunAdi"),
        ("Fiyat", "Fiyat"), ("StokAdedi", "StokAdedi"), ("GarantiSuresi", "GarantiSuresi"),
    ]
    rows = product_repository.search_products(connection, None, None, None)
    return send_report(format, "urunler", "Ürünler", columns, rows)
