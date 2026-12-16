// login.js: Giriş formu. Kullanıcı adı ve şifreyi backend'e FORM verisi olarak gönderir
// (JSON değil; FastAPI'nin OAuth2PasswordRequestForm'u form bekler).

if (getToken()) window.location.href = "home.html"; // Zaten giriş yapılmışsa doğrudan ana sayfaya git

const form = document.getElementById("login-form"); // index.html'deki giriş formu
const messageBox = document.getElementById("message"); // Hata mesajının yazılacağı kutu

function showError(text) { // Ekranda hata mesajı gösterir
  messageBox.textContent = text; // Metni güvenli şekilde yaz (innerHTML değil, kod çalıştırılamaz)
  messageBox.hidden = false; // Gizli olan mesaj kutusunu görünür yap
}

form.addEventListener("submit", async (event) => { // "Giriş Yap"a basılınca (veya Enter) çalışır
  event.preventDefault(); // Tarayıcının sayfayı yenilemesini engelle, isteği kendimiz atacağız
  messageBox.hidden = true; // Önceki denemeden kalan hata mesajını gizle

  const username = form.username.value.trim(); // Kullanıcı adını al, baştaki/sondaki boşlukları sil
  const password = form.password.value; // Şifreyi al (boşluk şifrenin parçası olabilir, trim yok)
  if (!username || !password) { // Alanlardan biri boşsa
    showError("Kullanıcı adı ve şifre boş bırakılamaz."); // Sunucuya gitmeden uyar
    return; // Fonksiyondan çık, istek atma
  }

  // Login için apiRequest kullanmıyoruz: buradaki 401 "oturum düştü" değil "şifre yanlış" demek.
  let response; // Sunucunun cevabı
  try {
    response = await fetch("/api/auth/login", { // Login adresine istek at
      method: "POST", // Veri gönderdiğimiz için POST
      body: new URLSearchParams({ username, password }), // JSON değil form verisi olarak gönder
    });
  } catch { // Sunucu kapalıysa veya ağ yoksa
    showError("Sunucuya ulaşılamadı."); // Türkçe mesaj göster
    return; // Devam etme
  }

  const data = await response.json().catch(() => null); // Cevap gövdesini JSON olarak oku

  if (response.ok) { // 200: giriş başarılı
    saveToken(data.access_token); // Gelen JWT'yi sakla
    window.location.href = "home.html"; // Ana sayfaya git
  } else if (response.status === 401) { // 401: kullanıcı adı veya şifre yanlış
    showError("Kullanıcı adı veya şifre hatalı."); // Hangisinin yanlış olduğunu söylemeyiz
  } else { // Diğer hatalar (ör. 403 = hesap pasif)
    showError(errorMessage(response.status, data)); // Backend'in Türkçe mesajını göster
  }
});
