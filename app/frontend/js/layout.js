// layout.js: Giriş yapılmış sayfaların ortak üst menüsü (bağlantılar, kullanıcı adı, çıkış).
// Her sayfa açılışında /api/auth/me çağrılır; gelen kullanıcı ve yetkiler sayfaya döndürülür.

// Dört yetki alanı ve ekrandaki Türkçe adları (yetkiler sayfası kullanır)
const PERMISSIONS = [
  ["OkumaYetkisi", "Okuma"],
  ["EklemeYetkisi", "Ekleme"],
  ["GuncellemeYetkisi", "Güncelleme"],
  ["SilmeYetkisi", "Silme"],
];

// Sayfadaki mesaj kutusuna başarı (yeşil) veya hata (kırmızı) mesajı yazar.
// Açık bir pencere varsa hata onun içinde gösterilir; arkadaki sayfada kalsa görünmezdi.
function showMessage(element, text, isError) {
  const dialog = document.querySelector("dialog[open]");
  if (isError && dialog) element = dialog.querySelector(".dialog-message");
  element.textContent = text;
  element.classList.remove("error", "success");
  element.classList.add(isError ? "error" : "success");
  element.hidden = false;
}

// Sayfadaki her pencerenin sağ üstüne × butonu ekler
function addCloseButtons() {
  for (const dialog of document.querySelectorAll("dialog")) {
    addButton(dialog, "×", () => dialog.close(), "close-button");
    dialog.lastElementChild.setAttribute("aria-label", "Kapat"); // Ekran okuyucu için
    dialog.addEventListener("close", () => { // Eski hata mesajı sonraki açılışta görünmesin
      dialog.querySelector(".dialog-message").hidden = true;
    });
  }
}

// Kullanıcının bir yetkisi var mı? Admin her şeyi yapabilir (backend de böyle kontrol eder).
// Sadece butonları göstermek/gizlemek içindir; asıl kontrol backend'de.
function can(user, permission) {
  return user.RolAdi === "Admin" || user[permission];
}

// Tablo satırına bir hücre ekler; metin textContent ile yazılır (innerHTML yok)
function addCell(row, text) {
  const cell = document.createElement("td");
  cell.textContent = text;
  row.appendChild(cell);
  return cell;
}

// Bir elemanın içine tıklanınca onClick çalıştıran buton ekler
function addButton(parent, text, onClick, className) {
  const button = document.createElement("button");
  button.type = "button";
  button.textContent = text;
  if (className) button.className = className;
  button.addEventListener("click", onClick);
  parent.appendChild(button);
}

// Listeyi <select> kutusuna seçenek olarak ekler. Ör: fillSelect(kutu, kategoriler, "KategoriID", "KategoriAdi")
function fillSelect(select, items, valueField, textField) {
  for (const item of items) {
    const option = document.createElement("option");
    option.value = item[valueField];
    option.textContent = item[textField];
    select.appendChild(option);
  }
}

function formatDate(value) { // "2026-12-16T10:30:00" veya "2026-12-16" -> "16.12.2026"
  // Saatsiz tarih (kampanya tarihleri) doğrudan çevrilir; new Date() saat dilimi yüzünden günü kaydırabilir
  if (value.length === 10) return value.split("-").reverse().join(".");
  return new Date(value).toLocaleDateString("tr-TR");
}

function formatDateTime(value) { // "2026-12-16T10:30:00" -> "16.12.2026 10:30:00"
  return new Date(value).toLocaleString("tr-TR");
}

// Liste boşsa tabloya tek satırlık bilgi yazar. Ör: addEmptyRow(tbody, "Ürün bulunamadı.", 7)
function addEmptyRow(tableBody, text, columnCount) {
  const row = document.createElement("tr");
  addCell(row, text).colSpan = columnCount;
  tableBody.appendChild(row);
}

// ---------- Sayfalama (bütün liste sayfaları kullanır) ----------

const PAGE_SIZE = 10; // Bir sayfada gösterilen satır sayısı

// Tablonun hemen altındaki "‹ Önceki  Sayfa 1 / 3  Sonraki ›" alanını bulur; yoksa oluşturur.
// Hangi sayfada olunduğu bu alanın data-page özelliğinde tutulur.
function getPagination(tableBody) {
  const table = tableBody.closest("table");
  const existing = table.nextElementSibling;
  if (existing && existing.classList.contains("pagination")) return existing;

  const bar = document.createElement("div");
  bar.className = "pagination";
  bar.dataset.page = "1";
  bar.hidden = true;
  addButton(bar, "‹ Önceki", null, "secondary");
  bar.appendChild(document.createElement("span"));
  addButton(bar, "Sonraki ›", null, "secondary");
  table.after(bar);
  return bar;
}

// Listeyi 10'arlı sayfalara bölüp tabloya yazar. createRow(kayıt) bir <tr> döndürür.
// Ör: showPagedRows(tableBody, products, createProductRow, "Ürün bulunamadı.", 7)
// Düzenleme/silmeden sonra liste yenilenince aynı sayfada kalınır (yeni aramada önce resetPage).
function showPagedRows(tableBody, items, createRow, emptyText, columnCount) {
  const bar = getPagination(tableBody);
  const [prevButton, pageInfo, nextButton] = bar.children;
  const pageCount = Math.max(1, Math.ceil(items.length / PAGE_SIZE));
  // Son sayfadaki tek kayıt silinirse o sayfa kalmaz: bir önceki sayfaya düşülür
  let page = Math.min(Number(bar.dataset.page), pageCount);

  function draw() {
    bar.dataset.page = page;
    tableBody.replaceChildren();
    if (items.length === 0) addEmptyRow(tableBody, emptyText, columnCount);
    // Ör: 2. sayfa -> slice(10, 20) -> 11.-20. kayıtlar
    for (const item of items.slice((page - 1) * PAGE_SIZE, page * PAGE_SIZE)) {
      tableBody.appendChild(createRow(item));
    }
    bar.hidden = pageCount === 1; // Tek sayfa varsa düğmeler görünmez
    pageInfo.textContent = "Sayfa " + page + " / " + pageCount;
    prevButton.disabled = page === 1;
    nextButton.disabled = page === pageCount;
  }

  // onclick (addEventListener değil): liste her yenilendiğinde eski dinleyicinin yerine geçer, birikmez
  prevButton.onclick = () => { page--; draw(); };
  nextButton.onclick = () => { page++; draw(); };
  draw();
}

// Yeni arama, filtre temizleme veya yeni kayıt sonrası 1. sayfadan başlatır
function resetPage(tableBody) {
  getPagination(tableBody).dataset.page = "1";
}

function formatMoney(value) { // 1234.5 -> "₺1.234,50"
  return Number(value).toLocaleString("tr-TR", { style: "currency", currency: "TRY" });
}

function logout() { // Çıkış butonuna basılınca çalışır
  clearToken(); // Token'ı sil (backend'de çıkış adresi yok, JWT'yi silmek yeterli)
  window.location.href = "/"; // Giriş sayfasına dön
}

function addMenuLink(nav, text, href) { // Menüye bir bağlantı ekler
  const link = document.createElement("a");
  link.textContent = text; // textContent: güvenli, HTML olarak çalışmaz
  link.href = href;
  if (window.location.pathname.endsWith(href)) link.className = "active"; // Açık olan sayfayı vurgula
  nav.appendChild(link);
}

// Sayfanın başında çağrılır: const user = await loadLayout();
async function loadLayout() {
  const user = await apiRequest("/api/auth/me"); // Giriş yapan kullanıcı ve yetkileri; token yoksa 401 -> giriş sayfası

  const header = document.getElementById("site-header"); // HTML'deki boş <header>; içini burada dolduruyoruz

  // Üst satır: solda mağaza adı, sağda kullanıcı ve çıkış
  const topRow = document.createElement("div");
  topRow.className = "top-row";

  const brand = document.createElement("a"); // Mağaza adı; tıklanınca ana sayfa
  brand.className = "brand";
  brand.textContent = "Teknoloji Mağazası";
  brand.href = "home.html";

  const userBox = document.createElement("div");
  userBox.className = "user-box";
  const name = document.createElement("span");
  name.textContent = user.AdSoyad + " (" + user.RolAdi + ")";
  userBox.appendChild(name);
  addButton(userBox, "Çıkış", logout);

  topRow.append(brand, userBox);
  header.appendChild(topRow);

  // Alt satır: sayfa bağlantıları
  const nav = document.createElement("nav");
  addMenuLink(nav, "Ana Sayfa", "home.html");
  if (can(user, "OkumaYetkisi")) { // Okuma yetkisi olanların gördüğü sayfalar
    addMenuLink(nav, "Satışlar", "sales.html");
    addMenuLink(nav, "Müşteriler", "customers.html");
    addMenuLink(nav, "Ürünler", "products.html");
    addMenuLink(nav, "Kategoriler", "categories.html");
    addMenuLink(nav, "Markalar", "brands.html");
    addMenuLink(nav, "Kampanyalar", "campaigns.html");
    addMenuLink(nav, "Raporlar", "reports.html");
    addMenuLink(nav, "İçe / Dışa Aktar", "import-export.html");
    addMenuLink(nav, "Silinen Kayıtlar", "deleted.html");
  }
  if (user.RolAdi === "Admin") { // Yalnızca Admin'e görünür (asıl kontrol backend'de)
    addMenuLink(nav, "Kullanıcılar", "users.html");
    addMenuLink(nav, "Yetkiler", "roles.html");
    addMenuLink(nav, "Yedekleme", "backups.html");
  }
  header.appendChild(nav);

  addCloseButtons();
  return user; // Sayfa, kullanıcının yetkilerine göre buton göstermek için bunu kullanır
}
