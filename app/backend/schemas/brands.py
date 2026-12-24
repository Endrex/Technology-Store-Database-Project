from typing import Annotated

from pydantic import BaseModel, ConfigDict, StringConstraints

# Bas/son bosluklar silinir; uzunluk veritabanindaki sutunla ayni
BrandName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=50)]


class BrandIn(BaseModel):
    """Ekleme ve guncelleme govdesi."""
    MarkaAdi: BrandName


class BrandOut(BaseModel):
    """Marka cevabi."""
    model_config = ConfigDict(from_attributes=True)

    MarkaID: int
    MarkaAdi: str
