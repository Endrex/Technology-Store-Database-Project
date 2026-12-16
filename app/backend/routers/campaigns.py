from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import require_permission
from repositories import campaign_repository, product_repository
from schemas.campaigns import CampaignIn, CampaignListItem, CampaignOut, CampaignProductIn

router = APIRouter(prefix="/api/campaigns", tags=["Campaigns"])


def get_campaign_or_404(connection, campaign_id: int) -> CampaignOut:
    """Kampanyayi urunleriyle birlikte getirir. Yoksa 404."""
    campaign = campaign_repository.get_campaign_by_id(connection, campaign_id)
    if campaign is None:
        raise HTTPException(status_code=404, detail="Kampanya bulunamadı.")

    return CampaignOut(
        KampanyaID=campaign.KampanyaID,
        KampanyaAdi=campaign.KampanyaAdi,
        IndirimOrani=campaign.IndirimOrani,
        BaslangicTarihi=campaign.BaslangicTarihi,
        BitisTarihi=campaign.BitisTarihi,
        Urunler=campaign_repository.list_campaign_products(connection, campaign_id),
    )


def check_dates(data: CampaignIn):
    """Bitis tarihi baslangictan once olamaz."""
    if data.BitisTarihi < data.BaslangicTarihi:
        raise HTTPException(status_code=422, detail="Bitiş tarihi başlangıç tarihinden önce olamaz.")


@router.get("", response_model=list[CampaignListItem],
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def list_campaigns(connection=Depends(get_db)):
    """Kampanyalari listeler."""
    return campaign_repository.list_campaigns(connection)


@router.get("/{campaign_id}", response_model=CampaignOut,
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def get_campaign(campaign_id: int, connection=Depends(get_db)):
    """Tek kampanyayi urunleriyle getirir."""
    return get_campaign_or_404(connection, campaign_id)


@router.post("", response_model=CampaignOut, status_code=201,
             dependencies=[Depends(require_permission("EklemeYetkisi"))])
def create_campaign(data: CampaignIn, connection=Depends(get_db)):
    """Yeni kampanya ekler. Urunler sonradan eklenir."""
    check_dates(data)
    campaign_id = campaign_repository.create_campaign(
        connection, data.KampanyaAdi, data.IndirimOrani, data.BaslangicTarihi, data.BitisTarihi,
    )
    connection.commit()
    return get_campaign_or_404(connection, campaign_id)


@router.put("/{campaign_id}", response_model=CampaignOut,
            dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def update_campaign(campaign_id: int, data: CampaignIn, connection=Depends(get_db)):
    """Kampanyanin adini, oranini ve tarihlerini gunceller."""
    get_campaign_or_404(connection, campaign_id)
    check_dates(data)
    campaign_repository.update_campaign(
        connection, campaign_id, data.KampanyaAdi, data.IndirimOrani,
        data.BaslangicTarihi, data.BitisTarihi,
    )
    connection.commit()
    return get_campaign_or_404(connection, campaign_id)


@router.delete("/{campaign_id}", status_code=204,
               dependencies=[Depends(require_permission("SilmeYetkisi"))])
def delete_campaign(campaign_id: int, connection=Depends(get_db)):
    """Kampanyayi ve urun baglantilarini siler. Urunlerin kendisi silinmez."""
    get_campaign_or_404(connection, campaign_id)
    campaign_repository.delete_campaign(connection, campaign_id)
    connection.commit()


@router.post("/{campaign_id}/products", response_model=CampaignOut, status_code=201,
             dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def add_product(campaign_id: int, data: CampaignProductIn, connection=Depends(get_db)):
    """Kampanyaya urun ekler."""
    get_campaign_or_404(connection, campaign_id)
    if product_repository.get_product_by_id(connection, data.UrunID) is None:
        raise HTTPException(status_code=404, detail="Ürün bulunamadı.")
    if campaign_repository.is_product_in_campaign(connection, campaign_id, data.UrunID):
        raise HTTPException(status_code=409, detail="Bu ürün zaten kampanyada.")

    campaign_repository.add_product(connection, campaign_id, data.UrunID)
    connection.commit()
    return get_campaign_or_404(connection, campaign_id)


@router.delete("/{campaign_id}/products/{product_id}", status_code=204,
               dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def remove_product(campaign_id: int, product_id: int, connection=Depends(get_db)):
    """Urunu kampanyadan cikarir. Urunun kendisi silinmez."""
    if not campaign_repository.is_product_in_campaign(connection, campaign_id, product_id):
        raise HTTPException(status_code=404, detail="Bu ürün kampanyada değil.")

    campaign_repository.remove_product(connection, campaign_id, product_id)
    connection.commit()
