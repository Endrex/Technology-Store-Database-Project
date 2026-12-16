from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import ADMIN_ROLE, require_admin
from repositories import role_repository, user_repository
from schemas.users import PasswordReset, UserCreate, UserOut, UserUpdate
from security import hash_password

# Kullanici yonetimi. Bu dosyadaki tum yollar yalnizca Admin'e acik
router = APIRouter(
    prefix="/api/users",
    tags=["Users"],
    dependencies=[Depends(require_admin)],
)


@router.get("", response_model=list[UserOut])
def list_users(connection=Depends(get_db)):
    """Tum kullanicilari listeler."""
    return user_repository.list_users(connection)


@router.post("", response_model=UserOut, status_code=201)
def create_user(data: UserCreate, connection=Depends(get_db)):
    """Yeni kullanici ekler. Sifre veritabanina hash'lenmis olarak yazilir."""
    if user_repository.get_user_by_username(connection, data.KullaniciAdi) is not None:
        raise HTTPException(status_code=409, detail="Bu kullanıcı adı zaten kayıtlı.")

    if role_repository.get_role_by_id(connection, data.RolID) is None:
        raise HTTPException(status_code=422, detail="Geçersiz rol.")

    user_id = user_repository.create_user(
        connection,
        role_id=data.RolID,
        username=data.KullaniciAdi,
        password_hash=hash_password(data.password),
        full_name=data.AdSoyad,
    )
    connection.commit()
    return user_repository.get_user_by_id(connection, user_id)


@router.put("/{user_id}", response_model=UserOut)
def update_user(user_id: int, data: UserUpdate, connection=Depends(get_db)):
    """Ad soyad, rol ve aktiflik durumunu gunceller. Son aktif Admin korunur."""
    user = user_repository.get_user_by_id(connection, user_id)
    if user is None:
        raise HTTPException(status_code=404, detail="Kullanıcı bulunamadı.")

    new_role = role_repository.get_role_by_id(connection, data.RolID)
    if new_role is None:
        raise HTTPException(status_code=422, detail="Geçersiz rol.")

    # Son aktif Admin pasiflestirilemez, rolu degistirilemez: sistem yoneticisiz kalmasin diye
    is_admin_now = user.RolAdi == ADMIN_ROLE and user.Aktif
    stays_admin = new_role.RolAdi == ADMIN_ROLE and data.Aktif
    if is_admin_now and not stays_admin:
        if user_repository.count_active_admins(connection) == 1:
            raise HTTPException(
                status_code=409,
                detail="Son aktif Admin pasifleştirilemez veya rolü değiştirilemez.",
            )

    user_repository.update_user(
        connection,
        user_id,
        role_id=data.RolID,
        full_name=data.AdSoyad,
        is_active=data.Aktif,
    )
    connection.commit()
    return user_repository.get_user_by_id(connection, user_id)


@router.put("/{user_id}/password", status_code=204)
def reset_password(user_id: int, data: PasswordReset, connection=Depends(get_db)):
    """Admin'in sifre sifirlamasi. Basariliysa 204 (govdesiz) doner."""
    if user_repository.get_user_by_id(connection, user_id) is None:
        raise HTTPException(status_code=404, detail="Kullanıcı bulunamadı.")

    user_repository.update_password(connection, user_id, hash_password(data.password))
    connection.commit()
