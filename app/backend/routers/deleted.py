from fastapi import APIRouter, Depends

from database import get_db
from dependencies import require_permission
from repositories import archive_repository
from schemas.deleted import DeletedCustomer, DeletedProduct

# Silinen kayitlar yalnizca goruntulenir; arsive yazma isini trigger'lar yapar
router = APIRouter(
    prefix="/api/deleted",
    tags=["Deleted"],
    dependencies=[Depends(require_permission("OkumaYetkisi"))],
)


@router.get("/products", response_model=list[DeletedProduct])
def list_deleted_products(connection=Depends(get_db)):
    """Silinen urunleri listeler."""
    return archive_repository.list_deleted_products(connection)


@router.get("/customers", response_model=list[DeletedCustomer])
def list_deleted_customers(connection=Depends(get_db)):
    """Silinen musterileri listeler."""
    return archive_repository.list_deleted_customers(connection)
