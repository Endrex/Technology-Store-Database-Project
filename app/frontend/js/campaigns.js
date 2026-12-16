// campaigns.js: Kampanya listesi, ekleme, düzenleme, silme ve kampanyaya ürün ekleme/çıkarma.
// Uçlar: GET/POST /api/campaigns, GET/PUT/DELETE /api/campaigns/{id}
//        POST /api/campaigns/{id}/products          (ürün ekle; gövde: { UrunID })
//        DELETE /api/campaigns/{id}/products/{urunId} (ürünü kampanyadan çıkar; ürünün kendisi silinmez)
// Kampanyaya ürün ekleme/çıkarma backend'de GuncellemeYetkisi ister (kampanyayı değiştirmek sayılır).

const message = document.getElementById("message");
const content = document.getElementById("content");
const tableBody = document.getElementById("campaign-rows");
const formSection = document.getElementById("form-section");
const form = document.getElementById("campaign-form");
const formTitle = document.getElementById("form-title");
const submitButton = document.getElementById("submit-button");
const cancelButton = document.getElementById("cancel-edit");

const panel = document.getElementById("campaign-products");
const panelTitle = document.getElementById("panel-title");
const panelMessage = document.getElementById("panel-message");
const panelRows = document.getElementById("campaign-product-rows");
const addProductForm = document.getElementById("add-product-form");
const productSelect = document.getElementById("product-select");

let user = null;
let editingId = null;      // null: ekleme modu; sayı: düzenlenen kampanyanın ID'si
let openCampaignId = null; // Ürün paneli açık olan kampanyanın ID'si
let allProducts = [];      // Ürün seçim kutusu için tüm ürünler

// Bugünün tarihi "2026-12-16" biçiminde (kampanya tarihleriyle metin olarak karşılaştırmak için)
function todayString() {
  const now = new Date();
  const month = String(now.getMonth() + 1).padStart(2, "0");
  const day = String(now.getDate()).padStart(2, "0");
  return now.getFullYear() + "-" + month + "-" + day;
}

// "YYYY-AA-GG" biçimindeki tarihler metin olarak doğru sıralanır, bu yüzden < ve > yeterli
function campaignStatus(campaign) {
  const today = todayString();
  if (today < campaign.BaslangicTarihi) return "Başlamadı";
  if (today > campaign.BitisTarihi) return "Bitti";
  return "Aktif"; // Satışta indirim sadece aktif kampanyalarda uygulanır
}

// ---------- Kampanya formu ----------

function resetForm() {
  editingId = null;
  form.reset();
  formTitle.textContent = "Yeni Kampanya";
  submitButton.textContent = "Ekle";
  cancelButton.hidden = true;
  formSection.hidden = !can(user, "EklemeYetkisi");
}

function startEdit(campaign) {
  editingId = campaign.KampanyaID;
  form.KampanyaAdi.value = campaign.KampanyaAdi;
  form.IndirimOrani.value = campaign.IndirimOrani;
  form.BaslangicTarihi.value = campaign.BaslangicTarihi; // date kutusu "YYYY-AA-GG" bekler, backend de öyle gönderir
  form.BitisTarihi.value = campaign.BitisTarihi;
  formTitle.textContent = "Kampanya Düzenle: " + campaign.KampanyaAdi;
  submitButton.textContent = "Kaydet";
  cancelButton.hidden = false;
  formSection.hidden = false;
  form.KampanyaAdi.focus();
}

form.addEventListener("submit", async (event) => {
  event.preventDefault();

  const data = {
    KampanyaAdi: form.KampanyaAdi.value.trim(),
    IndirimOrani: Number(form.IndirimOrani.value),
    BaslangicTarihi: form.BaslangicTarihi.value,
    BitisTarihi: form.BitisTarihi.value,
  };
  if (!data.KampanyaAdi) {
    showMessage(message, "Kampanya adı boş bırakılamaz.", true);
    return;
  }
  if (data.BitisTarihi < data.BaslangicTarihi) {
    showMessage(message, "Bitiş tarihi başlangıç tarihinden önce olamaz.", true);
    return;
  }

  try {
    if (editingId === null) {
      const created = await apiRequest("/api/campaigns", { method: "POST", json: data });
      showMessage(message, "Kampanya eklendi. Aşağıdan ürünlerini ekleyebilirsiniz.", false);
      renderPanel(created); // Ürünler sonradan eklendiği için paneli hemen aç
    } else {
      const updated = await apiRequest("/api/campaigns/" + editingId, { method: "PUT", json: data });
      showMessage(message, "Kampanya güncellendi.", false);
      if (openCampaignId === updated.KampanyaID) renderPanel(updated); // Açık paneldeki oran/başlık da güncellensin
    }
    resetForm();
    await loadCampaigns();
  } catch (error) {
    showMessage(message, error.message, true);
  }
});

cancelButton.addEventListener("click", resetForm);

// ---------- Kampanya listesi ve silme ----------

async function deleteCampaign(campaign) {
  if (!confirm('"' + campaign.KampanyaAdi + '" kampanyası silinsin mi? (Ürünler silinmez, sadece kampanyadan çıkar.)')) return;
  try {
    await apiRequest("/api/campaigns/" + campaign.KampanyaID, { method: "DELETE" });
    showMessage(message, "Kampanya silindi.", false);
    if (editingId === campaign.KampanyaID) resetForm();
    if (openCampaignId === campaign.KampanyaID) closePanel();
    await loadCampaigns();
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

async function loadCampaigns() {
  const campaigns = await apiRequest("/api/campaigns");
  tableBody.replaceChildren();
  if (campaigns.length === 0) {
    addEmptyRow(tableBody, "Kampanya yok.", 6);
    return;
  }

  for (const campaign of campaigns) {
    const row = document.createElement("tr");
    addCell(row, campaign.KampanyaAdi);
    addCell(row, "%" + campaign.IndirimOrani);
    addCell(row, formatDate(campaign.BaslangicTarihi));
    addCell(row, formatDate(campaign.BitisTarihi));
    addCell(row, campaignStatus(campaign));
    const actions = addCell(row, "");
    addButton(actions, "Ürünler", () => openPanel(campaign.KampanyaID)); // Okuma yetkisi yeterli
    if (can(user, "GuncellemeYetkisi")) addButton(actions, "Düzenle", () => startEdit(campaign));
    if (can(user, "SilmeYetkisi")) addButton(actions, "Sil", () => deleteCampaign(campaign), "danger");
    tableBody.appendChild(row);
  }
}

// ---------- Kampanyanın ürünleri paneli ----------

async function openPanel(campaignId) {
  try {
    const campaign = await apiRequest("/api/campaigns/" + campaignId);
    renderPanel(campaign);
    panel.scrollIntoView({ behavior: "smooth" });
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

function closePanel() {
  openCampaignId = null;
  panel.hidden = true;
}

// Paneli kampanyanın güncel hâliyle (GET veya POST cevabı) yeniden çizer
function renderPanel(campaign) {
  openCampaignId = campaign.KampanyaID;
  panelTitle.textContent = campaign.KampanyaAdi + " (%" + campaign.IndirimOrani + " indirim) - Ürünler";
  panelMessage.hidden = true;
  panelRows.replaceChildren();

  if (campaign.Urunler.length === 0) addEmptyRow(panelRows, "Bu kampanyada ürün yok.", 4);
  for (const product of campaign.Urunler) {
    const row = document.createElement("tr");
    addCell(row, product.UrunAdi);
    addCell(row, formatMoney(product.Fiyat));
    // Sadece bilgi amaçlı; satışta asıl hesabı backend yapar (aktif kampanyaların en yüksek indirimi)
    addCell(row, formatMoney(product.Fiyat * (100 - campaign.IndirimOrani) / 100));
    const actions = addCell(row, "");
    if (can(user, "GuncellemeYetkisi")) {
      addButton(actions, "Çıkar", () => removeProduct(campaign, product), "danger");
    }
    panelRows.appendChild(row);
  }

  // Seçim kutusuna sadece kampanyada OLMAYAN ürünler konur
  const inCampaign = new Set(campaign.Urunler.map((product) => product.UrunID));
  productSelect.replaceChildren(new Option("Ürün seçin", ""));
  for (const product of allProducts) {
    if (!inCampaign.has(product.UrunID)) {
      productSelect.appendChild(new Option(product.UrunAdi + " (" + formatMoney(product.Fiyat) + ")", product.UrunID));
    }
  }

  addProductForm.hidden = !can(user, "GuncellemeYetkisi");
  panel.hidden = false;
}

addProductForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  const productId = Number(productSelect.value);
  if (!productId) {
    showMessage(panelMessage, "Bir ürün seçin.", true);
    return;
  }
  try {
    const campaign = await apiRequest("/api/campaigns/" + openCampaignId + "/products", {
      method: "POST",
      json: { UrunID: productId },
    });
    renderPanel(campaign); // POST cevabı kampanyanın güncel ürün listesini içerir
    showMessage(panelMessage, "Ürün kampanyaya eklendi.", false);
  } catch (error) {
    showMessage(panelMessage, error.message, true); // ör. 409 "Bu ürün zaten kampanyada."
  }
});

async function removeProduct(campaign, product) {
  if (!confirm('"' + product.UrunAdi + '" kampanyadan çıkarılsın mı?')) return;
  try {
    // Cevap 204 (gövde yok), bu yüzden kampanya yeniden istenir
    await apiRequest("/api/campaigns/" + campaign.KampanyaID + "/products/" + product.UrunID, { method: "DELETE" });
    renderPanel(await apiRequest("/api/campaigns/" + campaign.KampanyaID));
    showMessage(panelMessage, "Ürün kampanyadan çıkarıldı.", false);
  } catch (error) {
    showMessage(panelMessage, error.message, true);
  }
}

document.getElementById("close-panel").addEventListener("click", closePanel);

// ---------- Sayfa açılışı ----------

async function initCampaigns() {
  user = await loadLayout();
  resetForm();
  allProducts = await apiRequest("/api/products");
  await loadCampaigns();
  content.hidden = false;
}

initCampaigns().catch((error) => showMessage(message, error.message, true));
