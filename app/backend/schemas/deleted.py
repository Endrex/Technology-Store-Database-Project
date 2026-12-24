from datetime import datetime

from pydantic import BaseModel, ConfigDict


class DeletedProduct(BaseModel):
    """Silinmis urun kaydi."""
    model_config = ConfigDict(from_attributes=True)

    UrunID: int
    UrunAdi: str
    KategoriAdi: str | None  # kategori sonradan silinmisse bos
    MarkaAdi: str | None
    Fiyat: float
    StokAdedi: int
    SilinmeTarihi: datetime
    SilenKullanici: str | None


class DeletedCustomer(BaseModel):
    """Silinmis musteri kaydi."""
    model_config = ConfigDict(from_attributes=True)

    MusteriID: int
    Ad: str
    Soyad: str
    Telefonlar: str | None
    Email: str | None
    Il: str
    Ilce: str
    SilinmeTarihi: datetime
    SilenKullanici: str | None
