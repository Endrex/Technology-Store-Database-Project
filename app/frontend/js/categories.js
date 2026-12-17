// categories.js: Kategori listesi, ekleme, düzenleme, silme.
// Uçlar: GET/POST /api/categories, PUT/DELETE /api/categories/{id}
// Butonlar kullanıcının yetkisine göre gösterilir; asıl kontrol backend'de.

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("category-rows");
const formDialog = document.getElementById("form-dialog");
const newButton = document.getElementById("new-button");
const form = document.getElementById("category-form");
const formTitle = document.getElementById("form-title");
const submitButton = document.getElementById("submit-button");
const cancelButton = document.getElementById("cancel-edit");

let user = null;
let editingId = null; // null: ekleme modu; sayı: düzenlenen kategorinin ID'si

// Formu ekleme moduna döndürür ve pencereyi kapatır
function resetForm() {
  editingId = null;
  form.reset();
  formTitle.textContent = "Yeni Kategori";
  submitButton.textContent = "Ekle";
  formDialog.close();
}

// Aynı formu düzenleme moduna alır ve seçilen kategoriyle doldurur
function startEdit(category) {
  editingId = category.KategoriID;
  form.KategoriAdi.value = category.KategoriAdi;
  form.Aciklama.value = category.Aciklama || "";
  formTitle.textContent = "Kategori Düzenle: " + category.KategoriAdi;
  submitButton.textContent = "Kaydet";
  formDialog.showModal(); // Pencereyi aç, arka planı kilitle
  form.KategoriAdi.focus();
}

async function deleteCategory(category) {
  if (!confirm('"' + category.KategoriAdi + '" kategorisi silinsin mi?')) return;
  try {
    await apiRequest("/api/categories/" + category.KategoriID, { method: "DELETE" });
    showMessage(message, "Kategori silindi.", false);
    if (editingId === category.KategoriID) resetForm();
    await loadCategories();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "İçinde ürün olan kategori silinemez."
  }
}

async function loadCategories() {
  const categories = await apiRequest("/api/categories");
  showPagedRows(tableBody, categories, createCategoryRow, "Kategori yok.", 3); // 10'arlı sayfalar (layout.js)
}

function createCategoryRow(category) {
  const row = document.createElement("tr");
  addCell(row, category.KategoriAdi);
  addCell(row, category.Aciklama || "-");
  const actions = addCell(row, "");
  if (can(user, "GuncellemeYetkisi")) addButton(actions, "Düzenle", () => startEdit(category));
  if (can(user, "SilmeYetkisi")) addButton(actions, "Sil", () => deleteCategory(category), "danger");
  return row;
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();

  const data = {
    KategoriAdi: form.KategoriAdi.value.trim(),
    Aciklama: form.Aciklama.value.trim() || null, // Boşsa "" değil null gönder
  };
  if (!data.KategoriAdi) {
    showMessage(message, "Kategori adı boş bırakılamaz.", true);
    return;
  }

  try {
    if (editingId === null) {
      await apiRequest("/api/categories", { method: "POST", json: data });
      showMessage(message, "Kategori eklendi.", false);
    } else {
      await apiRequest("/api/categories/" + editingId, { method: "PUT", json: data });
      showMessage(message, "Kategori güncellendi.", false);
    }
    resetForm();
    await loadCategories();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Bu kategori zaten kayıtlı."
  }
});

cancelButton.addEventListener("click", resetForm);
newButton.addEventListener("click", () => {
  resetForm(); // Yarım kalmış bir düzenlemeden bilgi kalmasın
  formDialog.showModal();
});

async function initCategories() {
  user = await loadLayout();
  resetForm();
  await loadCategories(); // Okuma yetkisi yoksa 403 mesajı gösterilir
  newButton.hidden = !can(user, "EklemeYetkisi");
  content.hidden = false;
}

initCategories().catch((error) => showMessage(message, error.message, true));
