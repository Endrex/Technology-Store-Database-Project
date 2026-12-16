from datetime import date
from typing import Literal

from fastapi import APIRouter, Depends, HTTPException, Response

from database import get_db
from dependencies import require_permission
from repositories import customer_repository, product_repository, report_repository, sale_repository
from services.report_service import create_csv, create_excel, create_pdf

# Raporlar yalnizca Okuma yetkisi ister
router = APIRouter(
    prefix="/api/reports",
    tags=["Reports"],
    dependencies=[Depends(require_permission("OkumaYetkisi"))],
)

# ?format= icin izin verilen degerler
ReportFormat = Literal["json", "pdf", "xlsx", "csv"]

EXCEL_TYPE = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"


def send_report(format: ReportFormat, filename: str, title: str, columns, rows):
    """Ayni sonucu istenen bicimde dondurur: ekran icin JSON, indirmek icin PDF, Excel ya da CSV."""
    if format == "pdf":
        content, media_type = create_pdf(title, columns, rows), "application/pdf"
    elif format == "xlsx":
        content, media_type = create_excel(title, columns, rows), EXCEL_TYPE
    elif format == "csv":
        content, media_type = create_csv(columns, rows), "text/csv"
    else:
        return [{field: getattr(row, field) for field, header in columns} for row in rows]

    return Response(
        content=content,
        media_type=media_type,
        headers={"Content-Disposition": f'attachment; filename="{filename}.{format}"'},
    )


@router.get("/customers")
def customer_report(first_name: str | None = None, last_name: str | None = None,
                    format: ReportFormat = "json", connection=Depends(get_db)):
    """R1 - Musteri arama raporu (usp_MusteriAra)."""
    columns = [
        ("MusteriID", "No"), ("Ad", "Ad"), ("Soyad", "Soyad"), ("Email", "E-posta"),
        ("Il", "İl"), ("Ilce", "İlçe"), ("Telefonlar", "Telefonlar"), ("KayitTarihi", "Kayıt Tarihi"),
    ]
    rows = customer_repository.search_customers(connection, first_name, last_name)
    return send_report(format, "musteri-raporu", "Müşteri Raporu", columns, rows)


@router.get("/products")
def product_report(name: str | None = None, category_id: int | None = None,
                   brand_id: int | None = None, format: ReportFormat = "json",
                   connection=Depends(get_db)):
    """R2 - Urun arama raporu (usp_UrunAra)."""
    columns = [
        ("UrunID", "No"), ("UrunAdi", "Ürün Adı"), ("Kategori", "Kategori"), ("Marka", "Marka"),
        ("Fiyat", "Fiyat (TL)"), ("StokAdedi", "Stok"), ("GarantiSuresi", "Garanti (Ay)"),
    ]
    rows = product_repository.search_products(connection, name, category_id, brand_id)
    return send_report(format, "urun-raporu", "Ürün Raporu", columns, rows)


@router.get("/sales")
def sales_report(start_date: date | None = None, end_date: date | None = None,
                 customer_name: str | None = None, format: ReportFormat = "json",
                 connection=Depends(get_db)):
    """R3 - Satis raporu (usp_SatisRaporu)."""
    if start_date and end_date and end_date < start_date:
        raise HTTPException(status_code=422, detail="Bitiş tarihi başlangıç tarihinden önce olamaz.")
    columns = [
        ("SatisID", "No"), ("SatisTarihi", "Tarih"), ("Musteri", "Müşteri"), ("Satici", "Satıcı"),
        ("OdemeTipi", "Ödeme Tipi"), ("UrunSayisi", "Ürün Sayısı"), ("ToplamTutar", "Toplam (TL)"),
    ]
    rows = sale_repository.search_sales(connection, start_date, end_date, customer_name)
    return send_report(format, "satis-raporu", "Satış Raporu", columns, rows)


@router.get("/critical-stock")
def critical_stock_report(format: ReportFormat = "json", connection=Depends(get_db)):
    """R4 - Kritik stok raporu (vw_KritikStok)."""
    columns = [
        ("UrunAdi", "Ürün Adı"), ("Kategori", "Kategori"), ("Marka", "Marka"), ("StokAdedi", "Stok"),
    ]
    rows = report_repository.critical_stock(connection)
    return send_report(format, "kritik-stok", "Kritik Stok Raporu", columns, rows)


@router.get("/campaign-products")
def campaign_products_report(format: ReportFormat = "json", connection=Depends(get_db)):
    """R5 - Kampanyali urunler raporu (vw_KampanyaliUrunler)."""
    columns = [
        ("KampanyaAdi", "Kampanya"), ("UrunAdi", "Ürün Adı"), ("Fiyat", "Fiyat (TL)"),
        ("IndirimOrani", "İndirim (%)"), ("IndirimliFiyat", "İndirimli Fiyat (TL)"),
        ("BitisTarihi", "Bitiş Tarihi"),
    ]
    rows = report_repository.campaign_products(connection)
    return send_report(format, "kampanyali-urunler", "Kampanyalı Ürünler", columns, rows)
