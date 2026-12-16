// brands.js: Marka listesi, ekleme, düzenleme, silme.
// Uçlar: GET/POST /api/brands, PUT/DELETE /api/brands/{id}
// Yapı categories.js ile aynı; sadece alan adları farklı.

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("brand-rows");
const formSection = document.getElementById("form-section");
const form = document.getElementById("brand-form");
const formTitle = document.getElementById("form-title");
const submitButton = document.getElementById("submit-button");
const cancelButton = document.getElementById("cancel-edit");

let user = null;
let editingId = null; // null: ekleme modu; sayı: düzenlenen markanın ID'si

function resetForm() {
  editingId = null;
  form.reset();
  formTitle.textContent = "Yeni Marka";
  submitButton.textContent = "Ekle";
  cancelButton.hidden = true;
  formSection.hidden = !can(user, "EklemeYetkisi");
}

function startEdit(brand) {
  editingId = brand.MarkaID;
  form.MarkaAdi.value = brand.MarkaAdi;
  formTitle.textContent = "Marka Düzenle: " + brand.MarkaAdi;
  submitButton.textContent = "Kaydet";
  cancelButton.hidden = false;
  formSection.hidden = false;
  form.MarkaAdi.focus();
}

async function deleteBrand(brand) {
  if (!confirm('"' + brand.MarkaAdi + '" markası silinsin mi?')) return;
  try {
    await apiRequest("/api/brands/" + brand.MarkaID, { method: "DELETE" });
    showMessage(message, "Marka silindi.", false);
    if (editingId === brand.MarkaID) resetForm();
    await loadBrands();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Ürünü olan marka silinemez."
  }
}

async function loadBrands() {
  const brands = await apiRequest("/api/brands");
  tableBody.replaceChildren();

  for (const brand of brands) {
    const row = document.createElement("tr");
    addCell(row, brand.MarkaAdi);
    const actions = addCell(row, "");
    if (can(user, "GuncellemeYetkisi")) addButton(actions, "Düzenle", () => startEdit(brand));
    if (can(user, "SilmeYetkisi")) addButton(actions, "Sil", () => deleteBrand(brand), "danger");
    tableBody.appendChild(row);
  }
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();

  const data = { MarkaAdi: form.MarkaAdi.value.trim() };
  if (!data.MarkaAdi) {
    showMessage(message, "Marka adı boş bırakılamaz.", true);
    return;
  }

  try {
    if (editingId === null) {
      await apiRequest("/api/brands", { method: "POST", json: data });
      showMessage(message, "Marka eklendi.", false);
    } else {
      await apiRequest("/api/brands/" + editingId, { method: "PUT", json: data });
      showMessage(message, "Marka güncellendi.", false);
    }
    resetForm();
    await loadBrands();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Bu marka zaten kayıtlı."
  }
});

cancelButton.addEventListener("click", resetForm);

async function initBrands() {
  user = await loadLayout();
  resetForm();
  await loadBrands();
  content.hidden = false;
}

initBrands().catch((error) => showMessage(message, error.message, true));
