// deleted.js: Silinen ürün ve müşteri arşivini gösterir (sadece okuma).
// Uçlar: GET /api/deleted/products, GET /api/deleted/customers
// Arşive yazma işini veritabanındaki trg_Urun_Sil ve trg_Musteri_Sil trigger'ları yapar.

const message = document.getElementById("message");
const content = document.getElementById("content");
const productRows = document.getElementById("deleted-product-rows");
const customerRows = document.getElementById("deleted-customer-rows");

function renderProducts(products) {
  if (products.length === 0) addEmptyRow(productRows, "Silinen ürün yok.", 7);
  for (const product of products) {
    const row = document.createElement("tr");
    addCell(row, product.UrunAdi);
    addCell(row, product.KategoriAdi || "-"); // Kategori sonradan silinmişse boş gelir
    addCell(row, product.MarkaAdi || "-");
    addCell(row, formatMoney(product.Fiyat));
    addCell(row, product.StokAdedi);
    addCell(row, formatDateTime(product.SilinmeTarihi));
    addCell(row, product.SilenKullanici || "-");
    productRows.appendChild(row);
  }
}

function renderCustomers(customers) {
  if (customers.length === 0) addEmptyRow(customerRows, "Silinen müşteri yok.", 6);
  for (const customer of customers) {
    const row = document.createElement("tr");
    addCell(row, customer.Ad + " " + customer.Soyad);
    addCell(row, customer.Telefonlar || "-");
    addCell(row, customer.Email || "-");
    addCell(row, customer.Il + " / " + customer.Ilce);
    addCell(row, formatDateTime(customer.SilinmeTarihi));
    addCell(row, customer.SilenKullanici || "-");
    customerRows.appendChild(row);
  }
}

async function initDeleted() {
  await loadLayout();
  const [products, customers] = await Promise.all([
    apiRequest("/api/deleted/products"),
    apiRequest("/api/deleted/customers"),
  ]);
  renderProducts(products);
  renderCustomers(customers);
  content.hidden = false;
}

initDeleted().catch((error) => showMessage(message, error.message, true));
