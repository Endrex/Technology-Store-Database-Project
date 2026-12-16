from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import require_permission
from repositories import brand_repository
from schemas.brands import BrandIn, BrandOut

# Her islem kendi yetkisini ister (Okuma / Ekleme / Guncelleme / Silme)
router = APIRouter(prefix="/api/brands", tags=["Brands"])


@router.get("", response_model=list[BrandOut],
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def list_brands(connection=Depends(get_db)):
    """Markalari listeler."""
    return brand_repository.list_brands(connection)


@router.post("", response_model=BrandOut, status_code=201,
             dependencies=[Depends(require_permission("EklemeYetkisi"))])
def create_brand(data: BrandIn, connection=Depends(get_db)):
    """Yeni marka ekler."""
    if brand_repository.get_brand_by_name(connection, data.MarkaAdi) is not None:
        raise HTTPException(status_code=409, detail="Bu marka zaten kayıtlı.")

    brand_id = brand_repository.create_brand(connection, data.MarkaAdi)
    connection.commit()
    return brand_repository.get_brand_by_id(connection, brand_id)


@router.put("/{brand_id}", response_model=BrandOut,
            dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def update_brand(brand_id: int, data: BrandIn, connection=Depends(get_db)):
    """Markanin adini gunceller."""
    if brand_repository.get_brand_by_id(connection, brand_id) is None:
        raise HTTPException(status_code=404, detail="Marka bulunamadı.")

    # Ayni ad BASKA bir markada varsa hata; kendi adini korumasi serbest
    same_name = brand_repository.get_brand_by_name(connection, data.MarkaAdi)
    if same_name is not None and same_name.MarkaID != brand_id:
        raise HTTPException(status_code=409, detail="Bu marka zaten kayıtlı.")

    brand_repository.update_brand(connection, brand_id, data.MarkaAdi)
    connection.commit()
    return brand_repository.get_brand_by_id(connection, brand_id)


@router.delete("/{brand_id}", status_code=204,
               dependencies=[Depends(require_permission("SilmeYetkisi"))])
def delete_brand(brand_id: int, connection=Depends(get_db)):
    """Markayi siler. Urunu varsa silmez."""
    if brand_repository.get_brand_by_id(connection, brand_id) is None:
        raise HTTPException(status_code=404, detail="Marka bulunamadı.")

    if brand_repository.count_products(connection, brand_id) > 0:
        raise HTTPException(status_code=409, detail="Ürünü olan marka silinemez.")

    brand_repository.delete_brand(connection, brand_id)
    connection.commit()
