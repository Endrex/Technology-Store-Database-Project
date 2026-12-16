// home.js: Ana sayfa. Hoş geldin mesajı ve giriş yapan kullanıcının rol yetkilerini gösterir.

const PERMISSIONS = [ // Yetki alanları ve ekranda görünecek Türkçe adları
  ["OkumaYetkisi", "Okuma"], // [JSON alan adı, ekrandaki ad]
  ["EklemeYetkisi", "Ekleme"],
  ["GuncellemeYetkisi", "Güncelleme"],
  ["SilmeYetkisi", "Silme"],
];

async function initHome() { // Sayfa açılınca çalışan ana fonksiyon
  const user = await loadLayout(); // Üst menüyü kur ve giriş yapan kullanıcıyı al (layout.js)

  document.getElementById("welcome").textContent = "Hoş geldiniz, " + user.AdSoyad + "."; // Başlığa kullanıcının adını yaz
  document.getElementById("role").textContent = user.RolAdi; // Rol adını yaz

  const list = document.getElementById("permissions"); // Yetkilerin listeleneceği <ul>
  for (const [field, label] of PERMISSIONS) { // Dört yetkiyi sırayla dolaş
    const item = document.createElement("li"); // Her yetki için bir liste satırı oluştur
    item.textContent = label + ": " + (user[field] ? "Var" : "Yok"); // Ör: "Silme: Yok"
    item.className = user[field] ? "yes" : "no"; // CSS'te yeşil (var) veya gri (yok) görünsün
    list.appendChild(item); // Satırı listeye ekle
  }
}

initHome().catch((error) => { // Bir hata olursa (ör. sunucu kapalı)
  document.getElementById("welcome").textContent = error.message; // Türkçe hata mesajını başlıkta göster
});
