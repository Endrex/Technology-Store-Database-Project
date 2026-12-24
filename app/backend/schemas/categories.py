from typing import Annotated

from pydantic import BaseModel, ConfigDict, StringConstraints

# Bas/son bosluklar silinir; uzunluklar veritabanindaki sutunlarla ayni
CategoryName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=50)]
Description = Annotated[str, StringConstraints(strip_whitespace=True, max_length=200)]


class CategoryIn(BaseModel):
    """Ekleme ve guncelleme govdesi."""
    KategoriAdi: CategoryName
    Aciklama: Description | None = None  # istege bagli


class CategoryOut(BaseModel):
    """Kategori cevabi."""
    model_config = ConfigDict(from_attributes=True)

    KategoriID: int
    KategoriAdi: str
    Aciklama: str | None
