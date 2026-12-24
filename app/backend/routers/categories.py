from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import require_permission
from repositories import category_repository
from schemas.categories import CategoryIn, CategoryOut

# Her islem kendi yetkisini ister (Okuma / Ekleme / Guncelleme / Silme)
router = APIRouter(prefix="/api/categories", tags=["Categories"])


@router.get("", response_model=list[CategoryOut],
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def list_categories(connection=Depends(get_db)):
    """Kategorileri listeler."""
    return category_repository.list_categories(connection)


@router.post("", response_model=CategoryOut, status_code=201,
             dependencies=[Depends(require_permission("EklemeYetkisi"))])
def create_category(data: CategoryIn, connection=Depends(get_db)):
    """Yeni kategori ekler."""
    if category_repository.get_category_by_name(connection, data.KategoriAdi) is not None:
        raise HTTPException(status_code=409, detail="Bu kategori zaten kayıtlı.")

    category_id = category_repository.create_category(connection, data.KategoriAdi, data.Aciklama)
    connection.commit()
    return category_repository.get_category_by_id(connection, category_id)


@router.put("/{category_id}", response_model=CategoryOut,
            dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def update_category(category_id: int, data: CategoryIn, connection=Depends(get_db)):
    """Kategorinin adini ve aciklamasini gunceller."""
    if category_repository.get_category_by_id(connection, category_id) is None:
        raise HTTPException(status_code=404, detail="Kategori bulunamadı.")

    # Ayni ad BASKA bir kategoride varsa hata; kendi adini korumasi serbest
    same_name = category_repository.get_category_by_name(connection, data.KategoriAdi)
    if same_name is not None and same_name.KategoriID != category_id:
        raise HTTPException(status_code=409, detail="Bu kategori zaten kayıtlı.")

    category_repository.update_category(connection, category_id, data.KategoriAdi, data.Aciklama)
    connection.commit()
    return category_repository.get_category_by_id(connection, category_id)


@router.delete("/{category_id}", status_code=204,
               dependencies=[Depends(require_permission("SilmeYetkisi"))])
def delete_category(category_id: int, connection=Depends(get_db)):
    """Kategoriyi siler. Icinde urun varsa silmez."""
    if category_repository.get_category_by_id(connection, category_id) is None:
        raise HTTPException(status_code=404, detail="Kategori bulunamadı.")

    if category_repository.count_products(connection, category_id) > 0:
        raise HTTPException(status_code=409, detail="İçinde ürün olan kategori silinemez.")

    category_repository.delete_category(connection, category_id)
    connection.commit()
