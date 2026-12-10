from datetime import datetime, timedelta, timezone

import bcrypt
import jwt

from config import JWT_EXPIRE_MINUTES, JWT_SECRET

JWT_ALGORITHM = "HS256"


# Sifre (bcrypt)

def hash_password(password: str) -> str:
    """Duz sifreden bcrypt hash'i uretir. Her seferinde yeni rastgele salt kullanilir."""
    return bcrypt.hashpw(password.encode("utf-8"), bcrypt.gensalt()).decode("ascii")


def verify_password(password: str, password_hash: str) -> bool:
    """Girilen sifre, veritabanindaki hash ile eslesiyor mu?"""
    try:
        return bcrypt.checkpw(password.encode("utf-8"), password_hash.encode("ascii"))
    except ValueError:
        # Hash bozuksa (orn. ornek verideki '-') ya da sifre 72 bayttan uzunsa
        return False


# Token (JWT)

def create_access_token(user) -> str:
    """Kullanici icin sureli bir JWT uretir ve JWT_SECRET ile imzalar.
    user: user_repository'nin dondurdugu satir (user.KullaniciID gibi)."""
    now = datetime.now(timezone.utc)
    payload = {
        "sub": str(user.KullaniciID),    # token kime ait
        "KullaniciAdi": user.KullaniciAdi,
        "RolAdi": user.RolAdi,
        "OkumaYetkisi": user.OkumaYetkisi,
        "EklemeYetkisi": user.EklemeYetkisi,
        "GuncellemeYetkisi": user.GuncellemeYetkisi,
        "SilmeYetkisi": user.SilmeYetkisi,
        "iat": now,                      # uretilme zamani
        "exp": now + timedelta(minutes=JWT_EXPIRE_MINUTES),  # son gecerlilik zamani
    }
    return jwt.encode(payload, JWT_SECRET, algorithm=JWT_ALGORITHM) # JWT secret ile imzalanır!


def decode_access_token(token: str) -> dict:
    """Imzayi ve sureyi kontrol eder; gecersizse jwt.InvalidTokenError firlatir."""
    return jwt.decode(token, JWT_SECRET, algorithms=[JWT_ALGORITHM])
