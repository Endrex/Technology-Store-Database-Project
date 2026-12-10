import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer

from database import get_db
from repositories import user_repository
from security import decode_access_token

# Istekteki "Authorization: Bearer <token>" basligini okur ve token metnini verir.
# tokenUrl: Swagger'daki Authorize penceresi kullanici adi/sifreyi bu adrese gonderip
# token'i kendisi alir.
# auto_error=False: baslik yoksa hatayi FastAPI degil biz (401 + Turkce mesaj) verelim.
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="/api/auth/login", auto_error=False)


def unauthorized() -> HTTPException:
    """Token yok ya da gecersiz oldugunda donecek 401 hatasi (Dokuman 10.4)."""
    return HTTPException(
        status_code=status.HTTP_401_UNAUTHORIZED,
        detail="Oturum açın.",
        headers={"WWW-Authenticate": "Bearer"},
    )


def get_current_user(
    token: str | None = Depends(oauth2_scheme),
    connection=Depends(get_db),
):
    """Token'i dogrular, kullaniciyi veritabanindan guncel haliyle dondurur."""
    # 1) Baslik hic gelmemis
    if token is None:
        raise unauthorized()

    # 2) Imza yanlis, suresi dolmus ya da icerik bozuk
    try:
        payload = decode_access_token(token)
        user_id = int(payload["sub"])
    except (jwt.InvalidTokenError, KeyError, ValueError):
        raise unauthorized()

    # 3) Token gecerli ama kullanici silinmis ya da pasiflestirilmis
    user = user_repository.get_user_by_id(connection, user_id)
    if user is None or not user.Aktif:
        raise unauthorized()

    return user
