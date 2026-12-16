// sales.js: Yeni satış (sepet), satış listesi (filtreli) ve satış detayı.
// Uçlar: GET  /api/sales?start_date=&end_date=&customer_name=  (usp_SatisRaporu procedure'u)
//        GET  /api/sales/{id}  (satış + ürün satırları)
//        POST /api/sales       gövde: { MusteriID, OdemeTipi, Satirlar: [{ UrunID, Adet }] }
// Satış silinmez ve değiştirilmez (backend'de böyle uç yok).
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

const detailPanel = document.getElementById("sale-detail");

let products = []; // Ürün listesi (fiyat ve stok bilgisiyle)
let cart = [];     // Sepet: [{ UrunID, UrunAdi, Fiyat, StokAdedi, Adet }]

// ---------- Sepet ----------

// Ürün seçim kutusunu doldurur; stokta olmayan ürün seçilemez
function fillProductSelect() {
  productSelect.replaceChildren(new Option("Ürün seçin", ""));
  for (const product of products) {
    const text = product.UrunAdi + " - " + formatMoney(product.Fiyat) + " (stok: " + product.StokAdedi + ")";
    const option = new Option(text, product.UrunID);
    option.disabled = product.StokAdedi === 0;
    productSelect.appendChild(option);
  }
}

function renderCart() {
  cartRows.replaceChildren();
  if (cart.length === 0) addEmptyRow(cartRows, "Sepet boş.", 5);

  let total = 0;
  for (const item of cart) {
    const lineTotal = item.Fiyat * item.Adet;
    total += lineTotal;

    const row = document.createElement("tr");
    addCell(row, item.UrunAdi);
    addCell(row, formatMoney(item.Fiyat));
    addCell(row, item.Adet);
    addCell(row, formatMoney(lineTotal));
    addButton(addCell(row, ""), "Kaldır", () => {
      cart = cart.filter((cartItem) => cartItem.UrunID !== item.UrunID);
      renderCart();
    }, "danger");
    cartRows.appendChild(row);
  }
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
    cart.push({ UrunID: product.UrunID, UrunAdi: product.UrunAdi, Fiyat: product.Fiyat, StokAdedi: product.StokAdedi, Adet: quantity });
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
    showMessage(message, "Satış #" + sale.SatisID + " kaydedildi. Toplam: " + formatMoney(sale.ToplamTutar), false);

    cart = [];
    renderCart();
    customerSelect.value = "";
    showDetail(sale); // Backend'in hesapladığı kesin fiyatlarla

    products = await apiRequest("/api/products"); // Stoklar değişti, listeyi yenile
    fillProductSelect();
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

  const sales = await apiRequest("/api/sales?" + params);
  saleRows.replaceChildren();
  if (sales.length === 0) {
    addEmptyRow(saleRows, "Satış bulunamadı.", 8);
    return;
  }

  for (const sale of sales) {
    const row = document.createElement("tr");
    addCell(row, sale.SatisID);
    addCell(row, formatDateTime(sale.SatisTarihi));
    addCell(row, sale.Musteri);
    addCell(row, sale.Satici);
    addCell(row, PAYMENT_TYPES[sale.OdemeTipi] || sale.OdemeTipi);
    addCell(row, sale.UrunSayisi);
    addCell(row, formatMoney(sale.ToplamTutar));
    addButton(addCell(row, ""), "Detay", () => openDetail(sale.SatisID));
    saleRows.appendChild(row);
  }
}

async function openDetail(saleId) {
  try {
    showDetail(await apiRequest("/api/sales/" + saleId));
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

function showDetail(sale) {
  document.getElementById("detail-title").textContent = "Satış #" + sale.SatisID;
  document.getElementById("detail-info").textContent =
    formatDateTime(sale.SatisTarihi) + " | Müşteri: " + sale.Musteri + " | Satıcı: " + sale.Satici +
    " | Ödeme: " + (PAYMENT_TYPES[sale.OdemeTipi] || sale.OdemeTipi);

  const rows = document.getElementById("detail-rows");
  rows.replaceChildren();
  for (const line of sale.Satirlar) {
    const row = document.createElement("tr");
    addCell(row, line.UrunAdi);
    addCell(row, line.Adet);
    addCell(row, formatMoney(line.BirimFiyat)); // Satış anındaki fiyat (indirim uygulanmış olabilir)
    addCell(row, formatMoney(line.SatirTutari));
    rows.appendChild(row);
  }
  document.getElementById("detail-total").textContent = formatMoney(sale.ToplamTutar);
  detailPanel.hidden = false;
  detailPanel.scrollIntoView({ behavior: "smooth" });
}

// ---------- Butonlar ve sayfa açılışı ----------

document.getElementById("add-to-cart").addEventListener("click", addToCart);
completeButton.addEventListener("click", completeSale);
document.getElementById("close-detail").addEventListener("click", () => { detailPanel.hidden = true; });

filterForm.addEventListener("submit", (event) => {
  event.preventDefault();
  if (filterStart.value && filterEnd.value && filterEnd.value < filterStart.value) {
    showMessage(message, "Bitiş tarihi başlangıç tarihinden önce olamaz.", true);
    return;
  }
  loadSales().catch((error) => showMessage(message, error.message, true));
});

document.getElementById("clear-filter").addEventListener("click", () => {
  filterForm.reset();
  loadSales().catch((error) => showMessage(message, error.message, true));
});

async function initSales() {
  const user = await loadLayout();

  if (can(user, "EklemeYetkisi")) {
    const [customers, productList] = await Promise.all([
      apiRequest("/api/customers"),
      apiRequest("/api/products"),
    ]);
    for (const customer of customers) {
      customerSelect.appendChild(new Option(customer.Ad + " " + customer.Soyad + " (" + customer.Il + ")", customer.MusteriID));
    }
    products = productList;
    fillProductSelect();
    renderCart();
    saleSection.hidden = false;
  }

  await loadSales();
  content.hidden = false;
}

initSales().catch((error) => showMessage(message, error.message, true));
