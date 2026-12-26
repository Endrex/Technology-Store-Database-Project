from datetime import datetime
from typing import Literal

from pydantic import BaseModel, ConfigDict, Field


class SaleLineIn(BaseModel):
    """Satistaki tek urun. Fiyat istenmez: fiyati backend belirler."""
    UrunID: int
    Adet: int = Field(gt=0)


class SaleIn(BaseModel):
    """Yeni satis govdesi."""
    MusteriID: int
    OdemeTipi: Literal["Nakit", "KrediKarti", "Havale"]  # yalnizca bu uc deger
    Satirlar: list[SaleLineIn] = Field(min_length=1)      # en az bir urun


class SaleLineUpdate(BaseModel):
    """Satis satirinin yeni adedi. Urun ve birim fiyat degistirilemez."""
    Adet: int = Field(gt=0)


class DiscountOut(BaseModel):
    """Bugun indirimde olan bir urun."""
    UrunID: int
    IndirimliFiyat: float


class SaleListItem(BaseModel):
    """Liste cevabi: usp_SatisRaporu'nun dondurdugu sutunlar."""
    model_config = ConfigDict(from_attributes=True)

    SatisID: int
    SatisTarihi: datetime
    Musteri: str
    Satici: str
    OdemeTipi: str
    UrunSayisi: int
    ToplamTutar: float


class SaleLineOut(BaseModel):
    """Satis ayrintisindaki tek satir."""
    model_config = ConfigDict(from_attributes=True)

    UrunID: int
    UrunAdi: str
    Adet: int
    BirimFiyat: float
    SatirTutari: float


class SaleOut(BaseModel):
    """Tek satis cevabi: baslik + urun satirlari."""
    SatisID: int
    SatisTarihi: datetime
    MusteriID: int
    Musteri: str
    Satici: str
    OdemeTipi: str
    ToplamTutar: float
    Satirlar: list[SaleLineOut]
