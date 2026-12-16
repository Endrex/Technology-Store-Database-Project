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
  if (user.RolAdi === "Admin") { // Yönetim bağlantıları yalnızca Admin'e görünür (asıl kontrol backend'de)
    addMenuLink(nav, "Kullanıcılar", "users.html"); // Kullanıcı yönetimi sayfası
    addMenuLink(nav, "Yetkiler", "roles.html"); // Rol yetkileri sayfası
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
