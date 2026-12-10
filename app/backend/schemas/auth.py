from pydantic import BaseModel, ConfigDict


class TokenResponse(BaseModel):
    """Basarili giristen sonra donen cevap."""
    access_token: str
    token_type: str = "bearer"


class CurrentUser(BaseModel):
    """GET /api/auth/me cevabi. Alan adlari veritabanindaki sutun adlariyla ayni."""
    # pyodbc satirindan (row.KullaniciAdi gibi) dogrudan okuyabilsin
    model_config = ConfigDict(from_attributes=True)

    KullaniciID: int
    KullaniciAdi: str
    AdSoyad: str
    RolAdi: str
    OkumaYetkisi: bool
    EklemeYetkisi: bool
    GuncellemeYetkisi: bool
    SilmeYetkisi: bool
