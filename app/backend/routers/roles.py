from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import ADMIN_ROLE, require_admin
from repositories import role_repository
from schemas.roles import RoleOut, RoleUpdate

# Rol yetkileri. Bu dosyadaki tum yollar yalnizca Admin'e acik
router = APIRouter(
    prefix="/api/roles",
    tags=["Roles"],
    dependencies=[Depends(require_admin)],
)


@router.get("", response_model=list[RoleOut])
def list_roles(connection=Depends(get_db)):
    """Rolleri ve yetkilerini listeler."""
    return role_repository.list_roles(connection)


@router.put("/{role_id}", response_model=RoleOut)
def update_role(role_id: int, data: RoleUpdate, connection=Depends(get_db)):
    """Bir rolun okuma/ekleme/guncelleme/silme yetkilerini degistirir."""
    role = role_repository.get_role_by_id(connection, role_id)
    if role is None:
        raise HTTPException(status_code=404, detail="Rol bulunamadı.")

    if role.RolAdi == ADMIN_ROLE:
        raise HTTPException(status_code=409, detail="Admin rolünün yetkileri değiştirilemez.")

    role_repository.update_role(
        connection,
        role_id,
        can_read=data.OkumaYetkisi,
        can_insert=data.EklemeYetkisi,
        can_update=data.GuncellemeYetkisi,
        can_delete=data.SilmeYetkisi,
    )
    connection.commit()
    return role_repository.get_role_by_id(connection, role_id)
