from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import require_permission
from repositories import archive_repository, brand_repository, category_repository, product_repository
from schemas.products import ProductIn, ProductListItem, ProductOut

router = APIRouter(prefix="/api/products", tags=["Products"])


def check_category_and_brand(connection, data: ProductIn):
    """Secilen kategori ve marka gercekten var mi? Ekleme ve guncelleme kullanir."""
    if category_repository.get_category_by_id(connection, data.KategoriID) is None:
        raise HTTPException(status_code=422, detail="Geçersiz kategori.")
    if brand_repository.get_brand_by_id(connection, data.MarkaID) is None:
        raise HTTPException(status_code=422, detail="Geçersiz marka.")


@router.get("", response_model=list[ProductListItem],
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def search_products(name: str | None = None, category_id: int | None = None,
                    brand_id: int | None = None, connection=Depends(get_db)):
    """Urunleri listeler. Ornek: /api/products?name=Sam&category_id=1"""
    return product_repository.search_products(connection, name, category_id, brand_id)


@router.get("/{product_id}", response_model=ProductOut,
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def get_product(product_id: int, connection=Depends(get_db)):
    """Tek urunun ayrintisini getirir."""
    product = product_repository.get_product_by_id(connection, product_id)
    if product is None:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı.")
    return product


@router.post("", response_model=ProductOut, status_code=201,
             dependencies=[Depends(require_permission("EklemeYetkisi"))])
def create_product(data: ProductIn, connection=Depends(get_db)):
    """Yeni urun ekler."""
    check_category_and_brand(connection, data)

    product_id = product_repository.create_product(
        connection, data.KategoriID, data.MarkaID, data.UrunAdi,
        data.Fiyat, data.StokAdedi, data.GarantiSuresi,
    )
    connection.commit()
    return product_repository.get_product_by_id(connection, product_id)


@router.put("/{product_id}", response_model=ProductOut,
            dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def update_product(product_id: int, data: ProductIn, connection=Depends(get_db)):
    """Urunun bilgilerini gunceller."""
    if product_repository.get_product_by_id(connection, product_id) is None:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı.")
    check_category_and_brand(connection, data)

    product_repository.update_product(
        connection, product_id, data.KategoriID, data.MarkaID, data.UrunAdi,
        data.Fiyat, data.StokAdedi, data.GarantiSuresi,
    )
    connection.commit()
    return product_repository.get_product_by_id(connection, product_id)


@router.delete("/{product_id}", status_code=204)
def delete_product(product_id: int, connection=Depends(get_db),
                   user=Depends(require_permission("SilmeYetkisi"))):
    """Urunu siler. Trigger, silinen urunu arsiv tablosuna yazar."""
    if product_repository.get_product_by_id(connection, product_id) is None:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı.")

    if product_repository.count_sales(connection, product_id) > 0:
        raise HTTPException(status_code=409, detail="Satışı olan ürün silinemez.")

    product_repository.delete_product(connection, product_id)
    archive_repository.set_product_deleter(connection, product_id, user.KullaniciAdi)
    connection.commit()
