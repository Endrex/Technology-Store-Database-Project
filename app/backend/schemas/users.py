from datetime import datetime
from typing import Annotated

from pydantic import AfterValidator, BaseModel, ConfigDict, Field, StringConstraints

# Ortak alan turleri

# Bas/son bosluklar silinir; bos birakilamaz. Uzunluklar veritabanindaki sutunlarla ayni.
Username = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=50)]
FullName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]


def _check_password_bytes(value: str) -> str:
    # bcrypt sifrenin yalnizca ilk 72 baytini kullanir; Turkce harfler 2 bayt tutar
    if len(value.encode("utf-8")) > 72:
        raise ValueError("Şifre en fazla 72 bayt olabilir.")
    return value


# Sifre: en az 8 karakter, en fazla 72 bayt. Bosluklar silinmez (sifrenin parcasi olabilir).
Password = Annotated[str, Field(min_length=8), AfterValidator(_check_password_bytes)]


# Istek (ön yüz → backend)

class UserCreate(BaseModel):
    """POST /api/users govdesi: yeni kullanici."""
    model_config = ConfigDict(extra="forbid")  # tanimsiz alan gelirse 422

    KullaniciAdi: Username
    AdSoyad: FullName
    RolID: int = Field(gt=0)
    password: Password


class UserUpdate(BaseModel):
    """PUT /api/users/{id} govdesi: ad soyad, rol, aktiflik."""
    model_config = ConfigDict(extra="forbid")

    AdSoyad: FullName
    RolID: int = Field(gt=0)
    Aktif: bool


class PasswordReset(BaseModel):
    """PUT /api/users/{id}/password govdesi: Admin'in sifre sifirlamasi."""
    model_config = ConfigDict(extra="forbid")

    password: Password


# Cevap (backend → ön yüz)

class UserOut(BaseModel):
    """Kullanici listesi / tek kullanici cevabi. SifreHash bilerek YOK."""
    model_config = ConfigDict(from_attributes=True)

    KullaniciID: int
    KullaniciAdi: str
    AdSoyad: str
    RolID: int
    RolAdi: str
    Aktif: bool
    OlusturmaTarihi: datetime
