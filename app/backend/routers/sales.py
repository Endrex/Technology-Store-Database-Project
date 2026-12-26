from datetime import date

import pyodbc
from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import require_permission
from repositories import customer_repository, product_repository, sale_repository
from schemas.sales import DiscountOut, SaleIn, SaleLineUpdate, SaleListItem, SaleOut
from services.sale_service import discounted_price, merge_lines

# Satisin tamami silinmez. Yalnizca satirin adedi duzeltilebilir ya da urun satistan cikarilabilir (iade)
router = APIRouter(prefix="/api/sales", tags=["Sales"])


def get_sale_or_404(connection, sale_id: int) -> SaleOut:
    """Satisi urun satirlariyla birlikte getirir. Yoksa 404."""
    sale = sale_repository.get_sale_by_id(connection, sale_id)
    if sale is None:
        raise HTTPException(status_code=404, detail="Satış bulunamadı.")

    return SaleOut(
        SatisID=sale.SatisID,
        SatisTarihi=sale.SatisTarihi,
        MusteriID=sale.MusteriID,
        Musteri=sale.Musteri,
        Satici=sale.Satici,
        OdemeTipi=sale.OdemeTipi,
        ToplamTutar=sale.ToplamTutar,
        Satirlar=sale_repository.list_sale_lines(connection, sale_id),
    )


def check_line_exists(sale: SaleOut, product_id: int) -> None:
    """Urun bu satista yoksa 404."""
    if product_id not in [line.UrunID for line in sale.Satirlar]:
        raise HTTPException(status_code=404, detail="Ürün bu satışta yok.")


@router.get("", response_model=list[SaleListItem],
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def search_sales(start_date: date | None = None, end_date: date | None = None,
                 customer_name: str | None = None, connection=Depends(get_db)):
    """Satislari listeler. Ornek: /api/sales?start_date=2026-12-01&customer_name=Ayse"""
    if start_date and end_date and end_date < start_date:
        raise HTTPException(status_code=422, detail="Bitiş tarihi başlangıç tarihinden önce olamaz.")
    return sale_repository.search_sales(connection, start_date, end_date, customer_name)


# "/{sale_id}" yolundan ONCE gelmeli; yoksa "discounts" kelimesi satis numarasi sanilir
@router.get("/discounts", response_model=list[DiscountOut],
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def list_discounts(connection=Depends(get_db)):
    """Bugun indirimde olan urunlerin indirimli fiyatlari. Satis kaydindaki hesabin aynisi kullanilir."""
    return [
        DiscountOut(UrunID=row.UrunID, IndirimliFiyat=discounted_price(row.Fiyat, row.IndirimOrani))
        for row in sale_repository.list_discounts(connection)
    ]


@router.get("/{sale_id}", response_model=SaleOut,
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def get_sale(sale_id: int, connection=Depends(get_db)):
    """Tek satisi urun satirlariyla getirir."""
    return get_sale_or_404(connection, sale_id)


@router.post("", response_model=SaleOut, status_code=201)
def create_sale(data: SaleIn, connection=Depends(get_db),
                user=Depends(require_permission("EklemeYetkisi"))):
    """Yeni satis yapar. Baslik ve butun satirlar tek transaction'da yazilir."""
    if customer_repository.get_customer_by_id(connection, data.MusteriID) is None:
        raise HTTPException(status_code=404, detail="Müşteri bulunamadı.")

    # 1) Hazirlik: her urunun fiyatini oku, kampanya varsa indirimi uygula
    quantities = merge_lines(data.Satirlar)  # {UrunID: adet}
    prices = {}                              # {UrunID: birim fiyat}
    for product_id in quantities:
        product = product_repository.get_product_by_id(connection, product_id)
        if product is None:
            raise HTTPException(status_code=404, detail="Ürün bulunamadı.")
        discount = sale_repository.get_best_discount(connection, product_id)
        prices[product_id] = discounted_price(product.Fiyat, discount)

    # 2) Kayit: baslik ve satirlar tek transaction'da. Satici, giris yapan kullanicidir
    try:
        sale_id = sale_repository.create_sale(
            connection, data.MusteriID, user.KullaniciID, data.OdemeTipi,
        )
        for product_id, quantity in quantities.items():
            sale_repository.add_sale_line(
                connection, sale_id, product_id, quantity, prices[product_id],
            )
        connection.commit()
    except pyodbc.Error as error:
        connection.rollback()
        # Yetersiz stok: trg_SatisDetay_Ekle'nin RAISERROR mesaji.
        # CK_Urun_StokAdedi: ayni anda iki satis olursa stogun eksiye dusmesini engelleyen CHECK kisiti
        if "Yetersiz stok" in str(error) or "CK_Urun_StokAdedi" in str(error):
            raise HTTPException(status_code=409, detail="Yetersiz stok.")
        raise

    return get_sale_or_404(connection, sale_id)


@router.put("/{sale_id}/lines/{product_id}", response_model=SaleOut,
            dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def update_sale_line(sale_id: int, product_id: int, data: SaleLineUpdate,
                     connection=Depends(get_db)):
    """Satistaki bir urunun adedini degistirir. Birim fiyat satis gunundeki gibi kalir."""
    sale = get_sale_or_404(connection, sale_id)
    check_line_exists(sale, product_id)

    try:
        sale_repository.update_sale_line(connection, sale_id, product_id, data.Adet)
        connection.commit()
    except pyodbc.Error as error:
        connection.rollback()
        # trg_SatisDetay_Guncelle: adet artisina stok yetmiyorsa islemi geri alir
        if "Yetersiz stok" in str(error) or "CK_Urun_StokAdedi" in str(error):
            raise HTTPException(status_code=409, detail="Yetersiz stok.")
        raise

    return get_sale_or_404(connection, sale_id)


@router.delete("/{sale_id}/lines/{product_id}", response_model=SaleOut,
               dependencies=[Depends(require_permission("SilmeYetkisi"))])
def delete_sale_line(sale_id: int, product_id: int, connection=Depends(get_db)):
    """Bir urunu satistan cikarir (iade). Stogu trg_SatisDetay_Sil geri ekler."""
    sale = get_sale_or_404(connection, sale_id)
    check_line_exists(sale, product_id)
    if len(sale.Satirlar) == 1:
        raise HTTPException(status_code=409, detail="Satıştaki son ürün silinemez.")

    sale_repository.delete_sale_line(connection, sale_id, product_id)
    connection.commit()
    return get_sale_or_404(connection, sale_id)
