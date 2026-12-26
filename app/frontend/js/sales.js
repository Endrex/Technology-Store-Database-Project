// sales.js: Yeni satış (sepet), satış listesi (filtreli) ve satış detayı.
// Uçlar: GET  /api/sales?start_date=&end_date=&customer_name=  (usp_SatisRaporu procedure'u)
//        GET  /api/sales/{id}  (satış + ürün satırları)
//        GET  /api/sales/discounts  (bugün indirimde olan ürünlerin indirimli fiyatları)
//        POST /api/sales       gövde: { MusteriID, OdemeTipi, Satirlar: [{ UrunID, Adet }] }
//        PUT    /api/sales/{id}/lines/{urunId}  gövde: { Adet }  (trg_SatisDetay_Guncelle çalışır)
//        DELETE /api/sales/{id}/lines/{urunId}  ürünü satıştan çıkarır (trg_SatisDetay_Sil çalışır)
// Fiyat GÖNDERİLMEZ: birim fiyatı ve kampanya indirimini backend belirler.

const PAYMENT_TYPES = { Nakit: "Nakit", KrediKarti: "Kredi Kartı", Havale: "Havale" }; // Veritabanı değeri -> ekrandaki ad

const message = document.getElementById("message");
const content = document.getElementById("content");
const saleSection = document.getElementById("sale-section");
const customerSelect = document.getElementById("customer-select");
const paymentSelect = document.getElementById("payment-select");
const productSelect = document.getElementById("product-select");
const quantityInput = document.getElementById("quantity-input");
const cartRows = document.getElementById("cart-rows");
const cartTotal = document.getElementById("cart-total");
const completeButton = document.getElementById("complete-sale");

const filterForm = document.getElementById("filter-form");
const filterStart = document.getElementById("filter-start");
const filterEnd = document.getElementById("filter-end");
const filterCustomer = document.getElementById("filter-customer");
const saleRows = document.getElementById("sale-rows");

const detailDialog = document.getElementById("sale-detail");

let user = null;   // Giriş yapan kullanıcı ve yetkileri
let products = []; // Ürün listesi (fiyat ve stok bilgisiyle)
let cart = [];     // Sepet: [{ UrunID, UrunAdi, Fiyat, SatisFiyati, Adet }]

// ---------- Sepet ----------

// Ürünleri ve indirimleri getirir. SatisFiyati: kampanya varsa indirimli fiyat, yoksa normal fiyat
async function loadProducts() {
  const [productList, discounts] = await Promise.all([
    apiRequest("/api/products"),
    apiRequest("/api/sales/discounts"),
  ]);
  products = productList;
  for (const product of products) {
    const discount = discounts.find((d) => d.UrunID === product.UrunID);
    product.SatisFiyati = discount ? discount.IndirimliFiyat : product.Fiyat;
  }
  fillProductSelect();
}

// Ürün seçim kutusunu doldurur; stokta olmayan ürün seçilemez
function fillProductSelect() {
  productSelect.replaceChildren(new Option("Ürün seçin", ""));
  for (const product of products) {
    const text = product.UrunAdi + " - " + formatMoney(product.SatisFiyati) +" (stok: " + product.StokAdedi + ")";
    const option = new Option(text, product.UrunID);
    option.disabled = product.StokAdedi === 0;
    productSelect.appendChild(option);
  }
}

function renderCart() {
  cartRows.replaceChildren();
  if (cart.length === 0) addEmptyRow(cartRows, "Sepet boş.", 6);

  let normalTotal = 0; // İndirimsiz tutar
  let total = 0;       // İndirimli tutar
  for (const item of cart) {
    const lineTotal = item.SatisFiyati * item.Adet;
    normalTotal += item.Fiyat * item.Adet;
    total += lineTotal;

    const row = document.createElement("tr");
    addCell(row, item.UrunAdi);
    addCell(row, formatMoney(item.Fiyat));
    addCell(row, item.SatisFiyati < item.Fiyat ? formatMoney(item.SatisFiyati) : "-"); // İndirim yoksa "-"
    addCell(row, item.Adet);
    addCell(row, formatMoney(lineTotal));
    addButton(addCell(row, ""), "Kaldır", () => {
      cart = cart.filter((cartItem) => cartItem.UrunID !== item.UrunID);
      renderCart();
    }, "danger");
    cartRows.appendChild(row);
  }
  document.getElementById("cart-normal").textContent = formatMoney(normalTotal);
  document.getElementById("cart-discount").textContent = formatMoney(normalTotal - total);
  cartTotal.textContent = formatMoney(total);
}

function addToCart() {
  const productId = Number(productSelect.value);
  const quantity = Number(quantityInput.value);

  if (!productId) {
    showMessage(message, "Bir ürün seçin.", true);
    return;
  }
  if (!Number.isInteger(quantity) || quantity < 1) {
    showMessage(message, "Adet en az 1 olan tam sayı olmalı.", true);
    return;
  }

  // Aynı ürün tekrar eklenirse yeni satır açılmaz, adedi artırılır
  const product = products.find((p) => p.UrunID === productId);
  const existing = cart.find((item) => item.UrunID === productId);
  const newQuantity = (existing ? existing.Adet : 0) + quantity;

  // Ön kontrol; asıl stok kontrolünü veritabanı trigger'ı yapar (trg_SatisDetay_Ekle)
  if (newQuantity > product.StokAdedi) {
    showMessage(message, "Yetersiz stok. " + product.UrunAdi + " için stokta " + product.StokAdedi + " adet var.", true);
    return;
  }

  if (existing) {
    existing.Adet = newQuantity;
  } else {
    cart.push({ UrunID: product.UrunID, UrunAdi: product.UrunAdi, Fiyat: product.Fiyat, SatisFiyati: product.SatisFiyati, Adet: quantity });
  }
  message.hidden = true;
  productSelect.value = "";
  quantityInput.value = 1;
  renderCart();
}

async function completeSale() {
  const customerId = Number(customerSelect.value);
  if (!customerId) {
    showMessage(message, "Bir müşteri seçin.", true);
    return;
  }
  if (cart.length === 0) {
    showMessage(message, "Sepete en az bir ürün ekleyin.", true);
    return;
  }

  const data = {
    MusteriID: customerId,
    OdemeTipi: paymentSelect.value, // "Nakit" | "KrediKarti" | "Havale"
    Satirlar: cart.map((item) => ({ UrunID: item.UrunID, Adet: item.Adet })), // Fiyat gönderilmez
  };

  completeButton.disabled = true; // Çift tıklamayla aynı satış iki kez kaydedilmesin
  try {
    const sale = await apiRequest("/api/sales", { method: "POST", json: data });
    showMessage(message, "Satış kaydedildi. Toplam: " + formatMoney(sale.ToplamTutar), false);

    cart = [];
    renderCart();
    customerSelect.value = "";

    await loadProducts(); // Stoklar değişti, listeyi yenile
    resetPage(saleRows);  // Yeni satış en üstte: 1. sayfaya dön
    await loadSales();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Yetersiz stok."
  } finally {
    completeButton.disabled = false;
  }
}

// ---------- Satış listesi ve detay ----------

async function loadSales() {
  const params = new URLSearchParams();
  if (filterStart.value) params.set("start_date", filterStart.value);
  if (filterEnd.value) params.set("end_date", filterEnd.value);
  if (filterCustomer.value.trim()) params.set("customer_name", filterCustomer.value.trim());

  // Bütün sonuçlar bir kez alınır; 10'arlı sayfalara bölme tarayıcıda yapılır (layout.js)
  const sales = await apiRequest("/api/sales?" + params);
  showPagedRows(saleRows, sales, createSaleRow, "Satış bulunamadı.", 8);
}

function createSaleRow(sale) {
  const row = document.createElement("tr");
  addCell(row, sale.SatisID);
  addCell(row, formatDateTime(sale.SatisTarihi));
  addCell(row, sale.Musteri);
  addCell(row, sale.Satici);
  addCell(row, PAYMENT_TYPES[sale.OdemeTipi] || sale.OdemeTipi);
  addCell(row, sale.UrunSayisi);
  addCell(row, formatMoney(sale.ToplamTutar));
  addButton(addCell(row, ""), "Detay", () => openDetail(sale.SatisID));
  return row;
}

async function openDetail(saleId) {
  try {
    showDetail(await apiRequest("/api/sales/" + saleId));
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

function showDetail(sale) {
  document.getElementById("detail-info").textContent = [ // Her bilgi ayrı satırda (CSS: pre-line)
    "Satış no: " + sale.SatisID,
    "Tarih: " + formatDateTime(sale.SatisTarihi),
    "Müşteri: " + sale.Musteri,
    "Satıcı: " + sale.Satici,
    "Ödeme: " + (PAYMENT_TYPES[sale.OdemeTipi] || sale.OdemeTipi),
  ].join("\n");

  detailDialog.querySelector(".dialog-message").hidden = true; // Önceki hata mesajı kalmasın
  const canUpdate = can(user, "GuncellemeYetkisi");
  const canDelete = can(user, "SilmeYetkisi");
  document.getElementById("detail-actions").hidden = !canUpdate && !canDelete; // Yetki yoksa sütun görünmez

  const rows = document.getElementById("detail-rows");
  rows.replaceChildren();
  for (const line of sale.Satirlar) {
    const row = document.createElement("tr");
    addCell(row, line.UrunAdi);
    const quantityCell = addCell(row, line.Adet);
    addCell(row, formatMoney(line.BirimFiyat)); // Satış anındaki fiyat (indirim uygulanmış olabilir)
    addCell(row, formatMoney(line.SatirTutari));
    if (canUpdate || canDelete) {
      const actions = addCell(row, "");
      if (canUpdate) addButton(actions, "Adet Değiştir", () => startQuantityEdit(sale, line, quantityCell, actions));
      if (canDelete) addButton(actions, "Sil", () => deleteLine(sale.SatisID, line), "danger");
    }
    rows.appendChild(row);
  }
  document.getElementById("detail-total").textContent = formatMoney(sale.ToplamTutar);
  if (!detailDialog.open) detailDialog.showModal(); // Pencereyi aç, arka planı kilitle
}

// Adet hücresini sayı kutusuna, butonları Kaydet / Vazgeç'e çevirir
function startQuantityEdit(sale, line, quantityCell, actions) {
  const input = document.createElement("input");
  input.type = "number";
  input.min = 1;
  input.value = line.Adet;
  input.addEventListener("keydown", (event) => {
    if (event.key === "Enter") saveQuantity(sale.SatisID, line, input.value);
  });
  quantityCell.replaceChildren(input);

  actions.replaceChildren();
  addButton(actions, "Kaydet", () => saveQuantity(sale.SatisID, line, input.value));
  addButton(actions, "Vazgeç", () => showDetail(sale)); // Tabloyu eski haliyle yeniden çiz
  input.select(); // İmleç kutuda, eski sayı seçili: doğrudan yazılabilir
}

// Yeni adedi kaydeder; stoğu ve toplamı trigger düzeltir
async function saveQuantity(saleId, line, value) {
  const quantity = Number(value);
  if (!Number.isInteger(quantity) || quantity < 1) {
    showMessage(message, "Adet en az 1 olan tam sayı olmalı.", true);
    return;
  }
  await saveLine(saleId, line, { method: "PUT", json: { Adet: quantity } });
}

// Ürünü satıştan çıkarır; adedi trigger stoğa geri ekler
async function deleteLine(saleId, line) {
  if (!confirm('"' + line.UrunAdi + '" satıştan çıkarılsın mı? ' + line.Adet + " adet stoğa geri eklenir.")) return;
  await saveLine(saleId, line, { method: "DELETE" });
}

// İsteği gönderir; cevapta satışın yeni hali gelir, pencere ve liste yenilenir
async function saveLine(saleId, line, options) {
  try {
    const sale = await apiRequest("/api/sales/" + saleId + "/lines/" + line.UrunID, options);
    showDetail(sale);
    showMessage(message, "Satış güncellendi. Yeni toplam: " + formatMoney(sale.ToplamTutar), false);
    await loadSales();
    if (can(user, "EklemeYetkisi")) await loadProducts(); // Sepetteki stok bilgisi de değişti
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Yetersiz stok."
  }
}

// ---------- Butonlar ve sayfa açılışı ----------

document.getElementById("add-to-cart").addEventListener("click", addToCart);
completeButton.addEventListener("click", completeSale);

filterForm.addEventListener("submit", (event) => {
  event.preventDefault();
  if (filterStart.value && filterEnd.value && filterEnd.value < filterStart.value) {
    showMessage(message, "Bitiş tarihi başlangıç tarihinden önce olamaz.", true);
    return;
  }
  resetPage(saleRows); // Yeni arama: 1. sayfadan başla
  loadSales().catch((error) => showMessage(message, error.message, true));
});

document.getElementById("clear-filter").addEventListener("click", () => {
  filterForm.reset();
  resetPage(saleRows);
  loadSales().catch((error) => showMessage(message, error.message, true));
});

async function initSales() {
  user = await loadLayout();

  if (can(user, "EklemeYetkisi")) {
    const customers = await apiRequest("/api/customers");
    for (const customer of customers) {
      customerSelect.appendChild(new Option(customer.Ad + " " + customer.Soyad + " (" + customer.Il + ")", customer.MusteriID));
    }
    await loadProducts();
    renderCart();
    saleSection.hidden = false;
  }

  await loadSales();
  content.hidden = false;
}

initSales().catch((error) => showMessage(message, error.message, true));
