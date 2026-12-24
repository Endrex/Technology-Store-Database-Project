// home.js: Ana sayfa. Hoş geldin mesajı ve sık kullanılan sayfaların listesi.

async function initHome() { // Sayfa açılınca çalışan ana fonksiyon
  const user = await loadLayout(); // Üst menüyü kur ve giriş yapan kullanıcıyı al (layout.js)

  document.getElementById("welcome").textContent = "Hoş geldiniz, " + user.AdSoyad + "."; // Başlığa kullanıcının adını yaz
  if (can(user, "OkumaYetkisi")) document.getElementById("summary").hidden = false; // Listeyi göster
}

initHome().catch((error) => { // Bir hata olursa (ör. sunucu kapalı)
  showMessage(document.getElementById("message"), error.message, true);
});
