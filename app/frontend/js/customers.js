// customers.js: Müşteri arama/listeleme, ekleme, düzenleme, silme. Bir müşterinin birden çok telefonu olabilir.
// Uçlar: GET /api/customers?first_name=&last_name=  (arama)
//        GET/PUT/DELETE /api/customers/{id}, POST /api/customers
//
// İKİ ÖNEMLİ KURAL (ayrıntı: FRONTEND_NOTLARI.md, "Müşteriler" bölümü):
// 1) Güncellemede Telefonlar listesinin TAMAMI gönderilir. Backend eski numaraların hepsini
//    silip gönderilen listeyi yazar; listede olmayan numara silinir.
// 2) E-posta boşsa "" değil null gönderilir. "" backend'de 422 hatası verir.

const PHONE_PATTERN = /^0[0-9]{10}$/; // Backend ile aynı kural: 0 ile başlayan 11 rakam

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("customer-rows");
const formDialog = document.getElementById("form-dialog");
const newButton = document.getElementById("new-button");
const form = document.getElementById("customer-form");
const formTitle = document.getElementById("form-title");
const submitButton = document.getElementById("submit-button");
const cancelButton = document.getElementById("cancel-edit");
const phoneList = document.getElementById("phone-list");
const filterForm = document.getElementById("filter-form");
const filterFirst = document.getElementById("filter-first");
const filterLast = document.getElementById("filter-last");

let user = null;
let editingId = null; // null: ekleme modu; sayı: düzenlenen müşterinin ID'si

// ---------- Telefon kutuları ----------

// Telefon listesine bir kutu ve yanına "Kaldır" butonu ekler
function addPhoneInput(value) {
  const row = document.createElement("div");
  row.className = "phone-row";

  const input = document.createElement("input");
  input.className = "phone-input";
  input.value = value || "";
  input.placeholder = "05321112233";
  input.maxLength = 11;
  input.inputMode = "numeric"; // Telefonda rakam klavyesi açılsın
  input.setAttribute("aria-label", "Telefon");
  row.appendChild(input);

  addButton(row, "Kaldır", () => row.remove(), "secondary");
  phoneList.appendChild(row);
}

// Ekrandaki tüm telefon kutularını okur; boş kutular atlanır
function readPhones() {
  const inputs = phoneList.querySelectorAll(".phone-input");
  return Array.from(inputs).map((input) => input.value.trim()).filter((phone) => phone !== "");
}

// ---------- Form ----------

function resetForm() {
  editingId = null;
  form.reset();
  phoneList.replaceChildren();
  addPhoneInput(); // Yeni müşteri için bir boş telefon kutusu
  formTitle.textContent = "Yeni Müşteri";
  submitButton.textContent = "Ekle";
  formDialog.close();
}

// Listede telefonlar tek metin ("0532..., 0216..."); düzenleme için liste hâli lazım,
// bu yüzden müşterinin tamamı GET /api/customers/{id} ile alınır.
async function startEdit(customerId) {
  try {
    const customer = await apiRequest("/api/customers/" + customerId);
    editingId = customer.MusteriID;
    form.Ad.value = customer.Ad;
    form.Soyad.value = customer.Soyad;
    form.Email.value = customer.Email || "";
    form.Il.value = customer.Il;
    form.Ilce.value = customer.Ilce;

    // Mevcut numaraların HEPSİ kutulara yazılır; kullanıcı silmediği sürece geri gönderilir
    phoneList.replaceChildren();
    for (const phone of customer.Telefonlar) addPhoneInput(phone);
    if (customer.Telefonlar.length === 0) addPhoneInput();

    formTitle.textContent = "Müşteri Düzenle: " + customer.Ad + " " + customer.Soyad;
    submitButton.textContent = "Kaydet";
    formDialog.showModal(); // Pencereyi aç, arka planı kilitle
    form.Ad.focus();
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();

  const phones = readPhones();
  const data = {
    Ad: form.Ad.value.trim(),
    Soyad: form.Soyad.value.trim(),
    Email: form.Email.value.trim() || null, // Boşsa null (kural 2)
    Il: form.Il.value.trim(),
    Ilce: form.Ilce.value.trim(),
    Telefonlar: phones, // Ekrandaki listenin tamamı (kural 1)
  };

  if (!data.Ad || !data.Soyad || !data.Il || !data.Ilce) {
    showMessage(message, "Ad, soyad, il ve ilçe boş bırakılamaz.", true);
    return;
  }
  const wrongPhone = phones.find((phone) => !PHONE_PATTERN.test(phone));
  if (wrongPhone) {
    showMessage(message, wrongPhone + ": Telefon 0 ile başlayan 11 rakam olmalı (ör. 05321112233).", true);
    return;
  }
  if (new Set(phones).size !== phones.length) { // Set tekrar edenleri teke indirir
    showMessage(message, "Aynı telefon iki kez yazılmış.", true);
    return;
  }

  try {
    if (editingId === null) {
      await apiRequest("/api/customers", { method: "POST", json: data });
      showMessage(message, "Müşteri eklendi.", false);
    } else {
      await apiRequest("/api/customers/" + editingId, { method: "PUT", json: data });
      showMessage(message, "Müşteri güncellendi.", false);
    }
    resetForm();
    await loadCustomers();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Bu e-posta zaten kayıtlı."
  }
});

// ---------- Liste ve silme ----------

async function deleteCustomer(customer) {
  if (!confirm('"' + customer.Ad + " " + customer.Soyad + '" silinsin mi?')) return;
  try {
    await apiRequest("/api/customers/" + customer.MusteriID, { method: "DELETE" });
    showMessage(message, "Müşteri silindi. Silinen kayıtlar arşivine yazıldı.", false);
    if (editingId === customer.MusteriID) resetForm();
    await loadCustomers();
  } catch (error) {
    showMessage(message, error.message, true); // ör. 409 "Satışı olan müşteri silinemez."
  }
}

async function loadCustomers() {
  const params = new URLSearchParams();
  if (filterFirst.value.trim()) params.set("first_name", filterFirst.value.trim());
  if (filterLast.value.trim()) params.set("last_name", filterLast.value.trim());

  const customers = await apiRequest("/api/customers?" + params);
  showPagedRows(tableBody, customers, createCustomerRow, "Müşteri bulunamadı.", 6); // 10'arlı sayfalar (layout.js)
}

function createCustomerRow(customer) {
  const row = document.createElement("tr");
  addCell(row, customer.Ad + " " + customer.Soyad);
  addCell(row, customer.Telefonlar || "-");
  addCell(row, customer.Email || "-");
  addCell(row, customer.Il + " / " + customer.Ilce);
  addCell(row, formatDate(customer.KayitTarihi));
  const actions = addCell(row, "");
  if (can(user, "GuncellemeYetkisi")) addButton(actions, "Düzenle", () => startEdit(customer.MusteriID));
  if (can(user, "SilmeYetkisi")) addButton(actions, "Sil", () => deleteCustomer(customer), "danger");
  return row;
}

// ---------- Butonlar ve sayfa açılışı ----------

document.getElementById("add-phone").addEventListener("click", () => addPhoneInput());
cancelButton.addEventListener("click", resetForm);
newButton.addEventListener("click", () => {
  resetForm(); // Yarım kalmış bir düzenlemeden bilgi kalmasın
  formDialog.showModal();
});

filterForm.addEventListener("submit", (event) => {
  event.preventDefault();
  resetPage(tableBody); // Yeni arama: 1. sayfadan başla
  loadCustomers().catch((error) => showMessage(message, error.message, true));
});

document.getElementById("clear-filter").addEventListener("click", () => {
  filterForm.reset();
  resetPage(tableBody);
  loadCustomers().catch((error) => showMessage(message, error.message, true));
});

async function initCustomers() {
  user = await loadLayout();
  resetForm();
  await loadCustomers();
  newButton.hidden = !can(user, "EklemeYetkisi");
  content.hidden = false;
}

initCustomers().catch((error) => showMessage(message, error.message, true));
