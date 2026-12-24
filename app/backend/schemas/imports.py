from pydantic import BaseModel


class ImportRowError(BaseModel):
    """Dosyadaki tek hata."""
    Satir: int
    Mesaj: str


class ImportResult(BaseModel):
    """Import sonucu. Hatalar doluysa hicbir kayit eklenmemistir (Eklenen = 0)."""
    Eklenen: int
    Hatalar: list[ImportRowError]
