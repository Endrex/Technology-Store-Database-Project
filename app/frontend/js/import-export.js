// import-export.js: CSV'den içe aktarma, CSV ve Excel olarak dışa aktarma.
// Uçlar: POST /api/import/customers|products   (dosya; cevap: { Eklenen, Hatalar: [{ Satir, Mesaj }] })
//        GET  /api/export/customers|products?format=csv|xlsx

// Dosyanın ilk satırında olması gereken başlıklar (kullanıcıya bilgi için; asıl kontrol backend'de)
const HEADERS = {
  customers: "Ad;Soyad;Email;Il;Ilce;Telefonlar",
  products: "KategoriAdi;MarkaAdi;UrunAdi;Fiyat;StokAdedi;GarantiSuresi",
};

const message = document.getElementById("message");
const content = document.getElementById("content");
const importForm = document.getElementById("import-form");
const importType = document.getElementById("import-type");
const importFile = document.getElementById("import-file");
const importButton = document.getElementById("import-button");
const errorSection = document.getElementById("error-section");
const errorRows = document.getElementById("error-rows");

function showHeaders() {
  document.getElementById("import-headers").textContent = HEADERS[importType.value];
}

async function importSelectedFile() {
  errorSection.hidden = true;
  const formData = new FormData(); // Dosya JSON ile gönderilemez, form verisi olarak gider
  formData.append("file", importFile.files[0]); // "file": backend'deki parametrenin adı

  importButton.disabled = true; // Çift tıklamayla aynı dosya iki kez yüklenmesin
  try {
    const result = await apiRequest("/api/import/" + importType.value, { method: "POST", formData: formData });
    if (result.Hatalar.length > 0) {
      showMessage(message, "Dosyada hata var, hiçbir kayıt eklenmedi.", true);
      showErrors(result.Hatalar);
    } else {
      showMessage(message, result.Eklenen + " kayıt eklendi.", false);
      importFile.value = "";
    }
  } catch (error) {
    showMessage(message, error.message, true); // ör. "Yalnızca .csv dosyası yüklenebilir."
  } finally {
    importButton.disabled = false;
  }
}

function showErrors(errors) {
  errorRows.replaceChildren();
  for (const error of errors) {
    const row = document.createElement("tr");
    addCell(row, error.Satir);
    addCell(row, error.Mesaj);
    errorRows.appendChild(row);
  }
  errorSection.hidden = false;
}

// type: "customers" | "products", format: "csv" | "xlsx"
async function exportFile(type, format) {
  const name = type === "customers" ? "musteriler" : "urunler";
  try {
    await downloadFile("/api/export/" + type + "?format=" + format, name + "." + format);
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

document.getElementById("customers-csv").addEventListener("click", () => exportFile("customers", "csv"));
document.getElementById("customers-xlsx").addEventListener("click", () => exportFile("customers", "xlsx"));
document.getElementById("products-csv").addEventListener("click", () => exportFile("products", "csv"));
document.getElementById("products-xlsx").addEventListener("click", () => exportFile("products", "xlsx"));

importType.addEventListener("change", showHeaders);
importForm.addEventListener("submit", (event) => {
  event.preventDefault();
  importSelectedFile();
});

async function initImportExport() {
  const user = await loadLayout();
  document.getElementById("import-section").hidden = !can(user, "EklemeYetkisi");
  showHeaders();
  content.hidden = false;
}

initImportExport().catch((error) => showMessage(message, error.message, true));
