from datetime import datetime
from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, StringConstraints

ProductName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]


class ProductIn(BaseModel):
    """Ekleme ve guncelleme govdesi."""
    KategoriID: int
    MarkaID: int
    UrunAdi: ProductName
    Fiyat: Decimal = Field(ge=0, max_digits=10, decimal_places=2)  # DECIMAL(10,2) ile ayni
    StokAdedi: int = Field(ge=0)
    GarantiSuresi: int = Field(default=24, ge=0, le=32767)  # ay; SMALLINT ust siniri


class ProductListItem(BaseModel):
    """Arama/liste cevabi: usp_UrunAra'nin dondurdugu sutunlar."""
    model_config = ConfigDict(from_attributes=True)

    UrunID: int
    UrunAdi: str
    Kategori: str
    Marka: str
    Fiyat: float
    StokAdedi: int
    GarantiSuresi: int


class ProductOut(BaseModel):
    """Tek urun cevabi. Duzenleme formu icin KategoriID ve MarkaID de var."""
    model_config = ConfigDict(from_attributes=True)

    UrunID: int
    UrunAdi: str
    KategoriID: int
    KategoriAdi: str
    MarkaID: int
    MarkaAdi: str
    Fiyat: float
    StokAdedi: int
    GarantiSuresi: int
    EklenmeTarihi: datetime
