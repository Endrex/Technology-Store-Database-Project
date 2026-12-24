from fastapi import APIRouter, Depends, HTTPException

from database import get_db
from dependencies import require_permission
from repositories import archive_repository, customer_repository
from schemas.customers import CustomerIn, CustomerListItem, CustomerOut

router = APIRouter(prefix="/api/customers", tags=["Customers"])


def get_customer_or_404(connection, customer_id: int) -> CustomerOut:
    """Musteriyi telefonlariyla birlikte getirir. Yoksa 404."""
    customer = customer_repository.get_customer_by_id(connection, customer_id)
    if customer is None:
        raise HTTPException(status_code=404, detail="Müşteri bulunamadı.")

    return CustomerOut(
        MusteriID=customer.MusteriID,
        Ad=customer.Ad,
        Soyad=customer.Soyad,
        Email=customer.Email,
        Il=customer.Il,
        Ilce=customer.Ilce,
        KayitTarihi=customer.KayitTarihi,
        Telefonlar=customer_repository.list_phones(connection, customer_id),
    )


def check_phones(connection, phones: list[str], customer_id: int | None = None):
    """Telefon listede iki kez yazilmis mi, baska bir musteride kayitli mi?
    customer_id: guncellenen musteri; kendi numaralarini korumasi serbest."""
    if len(set(phones)) != len(phones):
        raise HTTPException(status_code=422, detail="Aynı telefon iki kez yazılmış.")

    for phone in phones:
        owner = customer_repository.get_phone_owner(connection, phone)
        if owner is not None and owner.MusteriID != customer_id:
            raise HTTPException(status_code=409, detail=f"{phone} başka bir müşteride kayıtlı.")


@router.get("", response_model=list[CustomerListItem],
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def search_customers(first_name: str | None = None, last_name: str | None = None,
                     connection=Depends(get_db)):
    """Musterileri listeler. Ornek: /api/customers?first_name=Ay"""
    return customer_repository.search_customers(connection, first_name, last_name)


@router.get("/{customer_id}", response_model=CustomerOut,
            dependencies=[Depends(require_permission("OkumaYetkisi"))])
def get_customer(customer_id: int, connection=Depends(get_db)):
    """Tek musteriyi telefonlariyla getirir."""
    return get_customer_or_404(connection, customer_id)


@router.post("", response_model=CustomerOut, status_code=201,
             dependencies=[Depends(require_permission("EklemeYetkisi"))])
def create_customer(data: CustomerIn, connection=Depends(get_db)):
    """Yeni musteriyi telefonlariyla birlikte ekler."""
    check_phones(connection, data.Telefonlar)
    if data.Email and customer_repository.get_customer_by_email(connection, data.Email) is not None:
        raise HTTPException(status_code=409, detail="Bu e-posta zaten kayıtlı.")

    customer_id = customer_repository.create_customer(
        connection, data.Ad, data.Soyad, data.Email, data.Il, data.Ilce,
    )
    customer_repository.replace_phones(connection, customer_id, data.Telefonlar)
    connection.commit()  # musteri ve telefonlari birlikte kaydedilir
    return get_customer_or_404(connection, customer_id)


@router.put("/{customer_id}", response_model=CustomerOut,
            dependencies=[Depends(require_permission("GuncellemeYetkisi"))])
def update_customer(customer_id: int, data: CustomerIn, connection=Depends(get_db)):
    """Musterinin bilgilerini ve telefon listesini gunceller."""
    get_customer_or_404(connection, customer_id)
    check_phones(connection, data.Telefonlar, customer_id)

    # Ayni e-posta BASKA bir musteride varsa hata
    if data.Email:
        same_email = customer_repository.get_customer_by_email(connection, data.Email)
        if same_email is not None and same_email.MusteriID != customer_id:
            raise HTTPException(status_code=409, detail="Bu e-posta zaten kayıtlı.")

    customer_repository.update_customer(
        connection, customer_id, data.Ad, data.Soyad, data.Email, data.Il, data.Ilce,
    )
    customer_repository.replace_phones(connection, customer_id, data.Telefonlar)
    connection.commit()
    return get_customer_or_404(connection, customer_id)


@router.delete("/{customer_id}", status_code=204)
def delete_customer(customer_id: int, connection=Depends(get_db),
                    user=Depends(require_permission("SilmeYetkisi"))):
    """Musteriyi siler. Trigger, musteriyi telefonlariyla arsive yazar."""
    get_customer_or_404(connection, customer_id)

    if customer_repository.count_sales(connection, customer_id) > 0:
        raise HTTPException(status_code=409, detail="Satışı olan müşteri silinemez.")

    customer_repository.delete_customer(connection, customer_id)
    archive_repository.set_customer_deleter(connection, customer_id, user.KullaniciAdi)
    connection.commit()
