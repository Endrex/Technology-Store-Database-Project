from fastapi import APIRouter, Depends, HTTPException, status
from fastapi.security import OAuth2PasswordRequestForm

from database import get_db
from dependencies import get_current_user
from repositories import user_repository
from schemas.auth import CurrentUser, TokenResponse
from security import create_access_token, verify_password

# Bu dosyadaki tum yollar /api/auth ile baslar; Swagger'da "Auth" grubunda gorunur
router = APIRouter(prefix="/api/auth", tags=["Auth"])


@router.post("/login", response_model=TokenResponse)
def login(form: OAuth2PasswordRequestForm = Depends(), connection=Depends(get_db)):
    """Kullanici adi ve sifreyi dogrular; dogruysa JWT dondurur.
    OAuth2 standardi geregi veri JSON degil form olarak gelir (username, password)."""
    user = user_repository.get_user_by_username(connection, form.username)

    # Kullanici yoksa da sifre yanlissa da ayni cevap: hangisinin yanlis oldugunu soylemeyiz
    if user is None or not verify_password(form.password, user.SifreHash):
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Kullanıcı adı veya şifre hatalı.",
        )

    # Sifre dogru ama hesap pasif
    if not user.Aktif:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Bu hesap pasif durumda.",
        )

    return TokenResponse(access_token=create_access_token(user))


@router.get("/me", response_model=CurrentUser)
def me(user=Depends(get_current_user)):
    """Token sahibi kullaniciyi ve rol yetkilerini dondurur."""
    return user
