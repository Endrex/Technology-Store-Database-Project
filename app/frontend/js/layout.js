// layout.js: Giriş yapılmış sayfaların ortak üst menüsü (menü, kullanıcı adı, çıkış).
// Her sayfa açılışında /api/auth/me çağrılır; gelen kullanıcı ve yetkiler sayfaya döndürülür.

// Dört yetki alanı ve ekrandaki Türkçe adları (ana sayfa ve yetkiler sayfası kullanır)
const PERMISSIONS = [
  ["OkumaYetkisi", "Okuma"],
  ["EklemeYetkisi", "Ekleme"],
  ["GuncellemeYetkisi", "Güncelleme"],
  ["SilmeYetkisi", "Silme"],
];

// Sayfadaki mesaj kutusuna başarı (yeşil) veya hata (kırmızı) mesajı yazar
function showMessage(element, text, isError) {
  element.textContent = text;
  element.className = isError ? "error" : "success";
  element.hidden = false;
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

function formatMoney(value) { // 1234.5 -> "₺1.234,50"
  return Number(value).toLocaleString("tr-TR", { style: "currency", currency: "TRY" });
}

function logout() { // Çıkış butonuna basılınca çalışır
  clearToken(); // Token'ı sil (backend'de çıkış adresi yok, JWT'yi silmek yeterli)
  window.location.href = "/"; // Giriş sayfasına dön
}

function addMenuLink(nav, text, href) { // Menüye bir bağlantı ekler
  const link = document.createElement("a"); // Yeni bir <a> (bağlantı) elemanı oluştur
  link.textContent = text; // Görünen yazı (textContent: güvenli, HTML olarak çalışmaz)
  link.href = href; // Tıklanınca gidilecek sayfa
  if (window.location.pathname.endsWith(href)) link.className = "active"; // Açık olan sayfanın bağlantısını vurgula
  nav.appendChild(link); // Bağlantıyı menüye ekle
}

// Sayfanın başında çağrılır: const user = await loadLayout();
async function loadLayout() {
  const user = await apiRequest("/api/auth/me"); // Giriş yapan kullanıcıyı ve yetkilerini al; token yoksa 401 -> giriş sayfası

  const header = document.getElementById("site-header"); // HTML'deki boş <header> elemanı

  const title = document.createElement("strong"); // Sol baştaki kalın başlık
  title.textContent = "Teknoloji Mağazası"; // Başlık yazısı
  header.appendChild(title); // Başlığı menü çubuğuna ekle

  const nav = document.createElement("nav"); // Bağlantıları tutacak <nav> elemanı
  addMenuLink(nav, "Ana Sayfa", "home.html"); // Herkesin gördüğü bağlantı
  if (can(user, "OkumaYetkisi")) { // Okuma yetkisi olanlar katalog sayfalarını görür
    addMenuLink(nav, "Satışlar", "sales.html");
    addMenuLink(nav, "Ürünler", "products.html");
    addMenuLink(nav, "Kategoriler", "categories.html");
    addMenuLink(nav, "Markalar", "brands.html");
    addMenuLink(nav, "Müşteriler", "customers.html");
    addMenuLink(nav, "Kampanyalar", "campaigns.html");
    addMenuLink(nav, "Silinen Kayıtlar", "deleted.html");
    addMenuLink(nav, "Raporlar", "reports.html");
    addMenuLink(nav, "İçe / Dışa Aktar", "import-export.html");
  }
  if (user.RolAdi === "Admin") { // Yönetim bağlantıları yalnızca Admin'e görünür (asıl kontrol backend'de)
    addMenuLink(nav, "Kullanıcılar", "users.html"); // Kullanıcı yönetimi sayfası
    addMenuLink(nav, "Yetkiler", "roles.html"); // Rol yetkileri sayfası
    addMenuLink(nav, "Yedekleme", "backups.html"); // Yedek alma ve yedekten dönme
  }
  header.appendChild(nav); // Menüyü çubuğa ekle

  const userInfo = document.createElement("span"); // Sağ taraftaki kullanıcı bilgisi
  userInfo.textContent = user.AdSoyad + " (" + user.RolAdi + ")"; // Ör: "Ali Yılmaz (Admin)"
  header.appendChild(userInfo); // Çubuğa ekle

  const logoutButton = document.createElement("button"); // Çıkış butonu
  logoutButton.textContent = "Çıkış"; // Buton yazısı
  logoutButton.addEventListener("click", logout); // Tıklanınca logout fonksiyonunu çalıştır
  header.appendChild(logoutButton); // Çubuğa ekle

  return user; // Sayfa, kullanıcının yetkilerine göre buton göstermek için bunu kullanır
}
