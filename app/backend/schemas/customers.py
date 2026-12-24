from datetime import datetime
from typing import Annotated

from pydantic import BaseModel, ConfigDict, StringConstraints

# Ad, Soyad, Il, Ilce: hepsi NVARCHAR(50) ve bos birakilamaz
Text50 = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=50)]
# Icinde bir @ olmali, bosluk olmamali
EmailText = Annotated[str, StringConstraints(strip_whitespace=True, max_length=100, pattern=r"^[^@\s]+@[^@\s]+$")]
# 0 ile baslayan 11 rakam: 05321112233
Phone = Annotated[str, StringConstraints(strip_whitespace=True, pattern=r"^0[0-9]{10}$")]


class CustomerIn(BaseModel):
    """Ekleme ve guncelleme govdesi. Telefonlar bir listedir."""
    Ad: Text50
    Soyad: Text50
    Email: EmailText | None = None  # istege bagli
    Il: Text50
    Ilce: Text50
    Telefonlar: list[Phone] = []


class CustomerListItem(BaseModel):
    """Arama/liste cevabi. Telefonlar tek metindir: '0532..., 0216...'"""
    model_config = ConfigDict(from_attributes=True)

    MusteriID: int
    Ad: str
    Soyad: str
    Email: str | None
    Il: str
    Ilce: str
    Telefonlar: str | None
    KayitTarihi: datetime


class CustomerOut(BaseModel):
    """Tek musteri cevabi. Telefonlar listedir (duzenleme formu icin)."""
    MusteriID: int
    Ad: str
    Soyad: str
    Email: str | None
    Il: str
    Ilce: str
    KayitTarihi: datetime
    Telefonlar: list[str]
