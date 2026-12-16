from datetime import date
from decimal import Decimal
from typing import Annotated

from pydantic import BaseModel, ConfigDict, Field, StringConstraints

CampaignName = Annotated[str, StringConstraints(strip_whitespace=True, min_length=1, max_length=100)]


class CampaignIn(BaseModel):
    """Ekleme ve guncelleme govdesi. Tarihler: "2026-12-31" """
    KampanyaAdi: CampaignName
    IndirimOrani: Decimal = Field(ge=0, le=100, decimal_places=2)  # yuzde
    BaslangicTarihi: date
    BitisTarihi: date


class CampaignProductIn(BaseModel):
    """Kampanyaya urun ekleme govdesi."""
    UrunID: int


class CampaignListItem(BaseModel):
    """Liste cevabi."""
    model_config = ConfigDict(from_attributes=True)

    KampanyaID: int
    KampanyaAdi: str
    IndirimOrani: float
    BaslangicTarihi: date
    BitisTarihi: date


class CampaignProduct(BaseModel):
    """Kampanyadaki tek urun."""
    model_config = ConfigDict(from_attributes=True)

    UrunID: int
    UrunAdi: str
    Fiyat: float


class CampaignOut(CampaignListItem):
    """Tek kampanya cevabi: liste alanlari + kampanyadaki urunler."""
    Urunler: list[CampaignProduct]
