from datetime import datetime

from pydantic import BaseModel


class BackupOut(BaseModel):
    """Listedeki bir yedek dosyasi."""
    DosyaAdi: str
    Tarih: datetime
    BoyutMB: float


class BackupCreated(BaseModel):
    DosyaAdi: str


class RestoreIn(BaseModel):
    """Geri donulecek yedek; listedeki dosya adlarindan biri."""
    DosyaAdi: str


class RestoreResult(BaseModel):
    Mesaj: str
    GuvenlikYedegi: str  # donmeden hemen once alinan yedek
