# Satisin is kurallari: satir birlestirme ve indirimli fiyat hesabi.
from decimal import ROUND_HALF_UP, Decimal


def merge_lines(lines) -> dict[int, int]:
    """Ayni urun birden cok satirda geldiyse adetlerini toplar.
    Sonuc: {UrunID: toplam adet}. Ornek: 5 nolu urun 2 + 3 adet -> {5: 5}"""
    quantities = {}
    for line in lines:
        quantities[line.UrunID] = quantities.get(line.UrunID, 0) + line.Adet
    return quantities


def discounted_price(price: Decimal, discount: Decimal | None) -> Decimal:
    """Indirimli fiyati hesaplar ve kurusa yuvarlar. Kampanya yoksa fiyat aynen kalir."""
    if discount is None:
        return price
    new_price = price * (100 - discount) / 100
    return new_price.quantize(Decimal("0.01"), rounding=ROUND_HALF_UP)
