// reports.js: Beş rapor; ekranda tablo, PDF ve Excel olarak.
// Uçlar: GET /api/reports/{rapor}?filtreler&format=json|pdf|xlsx

// Her raporun başlığı ve sütunları: [backend'deki alan, ekrandaki başlık, biçimlendirme fonksiyonu]
// Anahtar (customers, products...) aynı zamanda adresin son kısmı.
const REPORTS = {
  customers: {
    title: "Müşteri Raporu",
    columns: [
      ["MusteriID", "No"], ["Ad", "Ad"], ["Soyad", "Soyad"], ["Email", "E-posta"],
      ["Il", "İl"], ["Ilce", "İlçe"], ["Telefonlar", "Telefonlar"], ["KayitTarihi", "Kayıt Tarihi", formatDate],
    ],
  },
  products: {
    title: "Ürün Raporu",
    columns: [
      ["UrunID", "No"], ["UrunAdi", "Ürün Adı"], ["Kategori", "Kategori"], ["Marka", "Marka"],
      ["Fiyat", "Fiyat", formatMoney], ["StokAdedi", "Stok"], ["GarantiSuresi", "Garanti (Ay)"],
    ],
  },
  sales: {
    title: "Satış Raporu",
    columns: [
      ["SatisID", "No"], ["SatisTarihi", "Tarih", formatDateTime], ["Musteri", "Müşteri"], ["Satici", "Satıcı"],
      ["OdemeTipi", "Ödeme Tipi"], ["UrunSayisi", "Ürün Sayısı"], ["ToplamTutar", "Toplam", formatMoney],
    ],
  },
  "critical-stock": {
    title: "Kritik Stok Raporu",
    columns: [["UrunAdi", "Ürün Adı"], ["Kategori", "Kategori"], ["Marka", "Marka"], ["StokAdedi", "Stok"]],
  },
  "campaign-products": {
    title: "Kampanyalı Ürünler",
    columns: [
      ["KampanyaAdi", "Kampanya"], ["UrunAdi", "Ürün Adı"], ["Fiyat", "Fiyat", formatMoney],
      ["IndirimOrani", "İndirim (%)"], ["IndirimliFiyat", "İndirimli Fiyat", formatMoney],
      ["BitisTarihi", "Bitiş Tarihi", formatDate],
    ],
  },
};

const message = document.getElementById("message");
const content = document.getElementById("content");
const form = document.getElementById("report-form");
const reportSelect = document.getElementById("report-select");
const tableHead = document.getElementById("report-head");
const tableBody = document.getElementById("report-rows");

// Seçili raporun filtre kutularını gösterir, diğerlerini gizler
function showFilters() {
  for (const label of form.querySelectorAll("[data-report]")) {
    label.hidden = label.dataset.report !== reportSelect.value;
  }
}

// Seçili rapor, dolu filtreler ve istenen biçimle adresi kurar
function reportUrl(format) {
  const params = new URLSearchParams({ format: format });
  for (const label of form.querySelectorAll("[data-report]")) {
    const input = label.querySelector("input, select");
    if (!label.hidden && input.value.trim()) params.set(input.name, input.value.trim());
  }
  return "/api/reports/" + reportSelect.value + "?" + params;
}

async function showReport() {
  try {
    const report = REPORTS[reportSelect.value];
    const data = await apiRequest(reportUrl("json"));

    document.getElementById("report-title").textContent = report.title;
    document.getElementById("report-count").textContent = "Kayıt sayısı: " + data.length;

    const headRow = document.createElement("tr");
    for (const [field, title] of report.columns) {
      const cell = document.createElement("th");
      cell.textContent = title;
      headRow.appendChild(cell);
    }
    tableHead.replaceChildren(headRow);

    // Ekranda 10'arlı sayfalar (layout.js); PDF ve Excel dosyasında bütün kayıtlar olur
    resetPage(tableBody); // Her yeni rapor 1. sayfadan başlar
    showPagedRows(tableBody, data, (item) => {
      const row = document.createElement("tr");
      for (const [field, title, format] of report.columns) {
        const value = item[field];
        if (value === null) addCell(row, "-");
        else addCell(row, format ? format(value) : value);
      }
      return row;
    }, "Kayıt bulunamadı.", report.columns.length);
    message.hidden = true;
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

// Aynı filtrelerle dosyayı indirir; format: "pdf" ya da "xlsx"
async function downloadReport(format) {
  try {
    await downloadFile(reportUrl(format), REPORTS[reportSelect.value].title + "." + format);
  } catch (error) {
    showMessage(message, error.message, true);
  }
}

form.addEventListener("submit", (event) => {
  event.preventDefault();
  showReport();
});
reportSelect.addEventListener("change", () => {
  showFilters();
  showReport();
});
document.getElementById("pdf-button").addEventListener("click", () => downloadReport("pdf"));
document.getElementById("excel-button").addEventListener("click", () => downloadReport("xlsx"));

async function initReports() {
  await loadLayout();
  const [categories, brands] = await Promise.all([apiRequest("/api/categories"), apiRequest("/api/brands")]);
  fillSelect(document.getElementById("category-select"), categories, "KategoriID", "KategoriAdi");
  fillSelect(document.getElementById("brand-select"), brands, "MarkaID", "MarkaAdi");

  for (const key in REPORTS) reportSelect.appendChild(new Option(REPORTS[key].title, key));
  showFilters();
  content.hidden = false;
  await showReport();
}

initReports().catch((error) => showMessage(message, error.message, true));
