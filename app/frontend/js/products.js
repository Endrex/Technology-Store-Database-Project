// products.js: Ürün arama/listeleme, ekleme, düzenleme, silme.
// Uçlar: GET /api/products?name=&category_id=&brand_id=  (arama, usp_UrunAra procedure'u)
//        GET/PUT/DELETE /api/products/{id}, POST /api/products
// Kategori ve marka seçenekleri GET /api/categories ve GET /api/brands'ten gelir.

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("product-rows");
const formDialog = document.getElementById("form-dialog");
const newButton = document.getElementById("new-button");
const form = document.getElementById("product-form");
const formTitle = document.getElementById("form-title");
const submitButton = document.getElementById("submit-button");
const cancelButton = document.getElementById("cancel-edit");
const filterForm = document.getElementById("filter-form");
const filterName = document.getElementById("filter-name");
const filterCategory = document.getElementById("filter-category");
const filterBrand = document.getElementById("filter-brand");

let user = null;
let editingId = null; // null: ekleme modu; sayı: düzenlenen ürünün ID'si

function resetForm() {
  editingId = null;
  form.reset(); // Garanti kutusu varsayılan 24'e döner
  formTitle.textContent = "Yeni Ürün";
  submitButton.textContent = "Ekle";
  formDialog.close();
}

// Listede sadece kategori/marka ADI var; formdaki seçim kutuları için ID'ler lazım,
// bu yüzden ürünün tamamı GET /api/products/{id} ile alınır.
async function startEdit(productId) {
  try {
    const product = await apiRequest("/api/products/" + productId);
    editingId = product.UrunID;
    form.UrunAdi.value = product.UrunAdi;
    form.KategoriID.value = product.KategoriID;
    form.MarkaID.value = product.MarkaID;
    form.Fiyat.value = product.Fiyat;
    form.StokAdedi.value = product.StokAdedi;
    form.GarantiSuresi.value = product.GarantiSuresi;
    formTitle.textContent = "Ürün Düzenle: " + product.UrunAdi;
    submitButton.textContent = "Kaydet";
    formDialog.showModal(); // Pencereyi aç, arka planı kilitle
    form.UrunAdi.focus();
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

async function deleteProduct(product) {
  if (!confirm('"' + product.UrunAdi + '" ürünü silinsin mi?')) return;
  try {
    await apiRequest("/api/products/" + product.UrunID, { method: "DELETE" });
    showMessage(message, "Ürün silindi. Silinen kayıtlar arşivine yazıldı.", false);
    if (editingId === product.UrunID) resetForm();
    await loadProducts();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Satışı olan ürün silinemez."
  }
}

async function loadProducts() {
  // Sadece doldurulan arama alanları adrese eklenir
  const params = new URLSearchParams();
  if (filterName.value.trim()) params.set("name", filterName.value.trim());
  if (filterCategory.value) params.set("category_id", filterCategory.value);
  if (filterBrand.value) params.set("brand_id", filterBrand.value);

  const products = await apiRequest("/api/products?" + params);
  showPagedRows(tableBody, products, createProductRow, "Ürün bulunamadı.", 7); // 10'arlı sayfalar (layout.js)
}

function createProductRow(product) {
  const row = document.createElement("tr");
  addCell(row, product.UrunAdi);
  addCell(row, product.Kategori);
  addCell(row, product.Marka);
  addCell(row, formatMoney(product.Fiyat));
  addCell(row, product.StokAdedi);
  addCell(row, product.GarantiSuresi + " ay");
  const actions = addCell(row, "");
  if (can(user, "GuncellemeYetkisi")) addButton(actions, "Düzenle", () => startEdit(product.UrunID));
  if (can(user, "SilmeYetkisi")) addButton(actions, "Sil", () => deleteProduct(product), "danger");
  return row;
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();

  // Boş alan ve negatif sayı kontrolünü tarayıcı yapar (required, min, step)
  const data = {
    KategoriID: Number(form.KategoriID.value),
    MarkaID: Number(form.MarkaID.value),
    UrunAdi: form.UrunAdi.value.trim(),
    Fiyat: Number(form.Fiyat.value),
    StokAdedi: Number(form.StokAdedi.value),
    GarantiSuresi: Number(form.GarantiSuresi.value),
  };
  if (!data.UrunAdi) {
    showMessage(message, "Ürün adı boş bırakılamaz.", true);
    return;
  }

  try {
    if (editingId === null) {
      await apiRequest("/api/products", { method: "POST", json: data });
      showMessage(message, "Ürün eklendi.", false);
    } else {
      await apiRequest("/api/products/" + editingId, { method: "PUT", json: data });
      showMessage(message, "Ürün güncellendi.", false);
    }
    resetForm();
    await loadProducts();
  } catch (error) {
    showMessage(message, error.message, true);
  }
});

cancelButton.addEventListener("click", resetForm);
newButton.addEventListener("click", () => {
  resetForm(); // Yarım kalmış bir düzenlemeden bilgi kalmasın
  formDialog.showModal();
});

filterForm.addEventListener("submit", (event) => {
  event.preventDefault();
  resetPage(tableBody); // Yeni arama: 1. sayfadan başla
  loadProducts().catch((error) => showMessage(message, error.message, true));
});

document.getElementById("clear-filter").addEventListener("click", () => {
  filterForm.reset();
  resetPage(tableBody);
  loadProducts().catch((error) => showMessage(message, error.message, true));
});

async function initProducts() {
  user = await loadLayout();

  // Kategori ve marka listeleri hem formda hem aramada kullanılır
  const [categories, brands] = await Promise.all([
    apiRequest("/api/categories"),
    apiRequest("/api/brands"),
  ]);
  fillSelect(form.KategoriID, categories, "KategoriID", "KategoriAdi");
  fillSelect(filterCategory, categories, "KategoriID", "KategoriAdi");
  fillSelect(form.MarkaID, brands, "MarkaID", "MarkaAdi");
  fillSelect(filterBrand, brands, "MarkaID", "MarkaAdi");

  resetForm();
  await loadProducts();
  newButton.hidden = !can(user, "EklemeYetkisi");
  content.hidden = false;
}

initProducts().catch((error) => showMessage(message, error.message, true));
