// deleted.js: Silinen ürün ve müşteri arşivini gösterir (sadece okuma).
// Uçlar: GET /api/deleted/products, GET /api/deleted/customers
// Arşive yazma işini veritabanındaki trg_Urun_Sil ve trg_Musteri_Sil trigger'ları yapar.

const message = document.getElementById("message");
const content = document.getElementById("content");
const productRows = document.getElementById("deleted-product-rows");
const customerRows = document.getElementById("deleted-customer-rows");

function createProductRow(product) {
  const row = document.createElement("tr");
  addCell(row, product.UrunAdi);
  addCell(row, product.KategoriAdi || "-"); // Kategori sonradan silinmişse boş gelir
  addCell(row, product.MarkaAdi || "-");
  addCell(row, formatMoney(product.Fiyat));
  addCell(row, product.StokAdedi);
  addCell(row, formatDateTime(product.SilinmeTarihi));
  addCell(row, product.SilenKullanici || "-");
  return row;
}

function createCustomerRow(customer) {
  const row = document.createElement("tr");
  addCell(row, customer.Ad + " " + customer.Soyad);
  addCell(row, customer.Telefonlar || "-");
  addCell(row, customer.Email || "-");
  addCell(row, customer.Il + " / " + customer.Ilce);
  addCell(row, formatDateTime(customer.SilinmeTarihi));
  addCell(row, customer.SilenKullanici || "-");
  return row;
}

async function initDeleted() {
  await loadLayout();
  const [products, customers] = await Promise.all([
    apiRequest("/api/deleted/products"),
    apiRequest("/api/deleted/customers"),
  ]);
  // İki tablonun sayfaları birbirinden bağımsız (10'arlı, layout.js)
  showPagedRows(productRows, products, createProductRow, "Silinen ürün yok.", 7);
  showPagedRows(customerRows, customers, createCustomerRow, "Silinen müşteri yok.", 6);
  content.hidden = false;
}

initDeleted().catch((error) => showMessage(message, error.message, true));
