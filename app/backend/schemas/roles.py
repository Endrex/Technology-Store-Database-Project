from pydantic import BaseModel, ConfigDict


class RoleUpdate(BaseModel):
    """PUT /api/roles/{id} govdesi: rolun dort yetkisi."""
    OkumaYetkisi: bool
    EklemeYetkisi: bool
    GuncellemeYetkisi: bool
    SilmeYetkisi: bool


class RoleOut(BaseModel):
    """Rol cevabi."""
    model_config = ConfigDict(from_attributes=True)

    RolID: int
    RolAdi: str
    OkumaYetkisi: bool
    EklemeYetkisi: bool
    GuncellemeYetkisi: bool
    SilmeYetkisi: bool
