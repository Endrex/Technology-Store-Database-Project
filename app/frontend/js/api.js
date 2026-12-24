// api.js: Token saklama ve backend'e istek atma. Tüm sayfalar bu dosyayı kullanır,
// böylece hata yönetimi tek yerde durur.

const TOKEN_KEY = "token"; // sessionStorage'da token'ın saklanacağı anahtar adı

// sessionStorage: tarayıcı sekmesi kapanınca token silinir.
function getToken() { // Kayıtlı token'ı okur
  return sessionStorage.getItem(TOKEN_KEY); // Token varsa metni, yoksa null döner
}

function saveToken(token) { // Girişten sonra token'ı kaydeder
  sessionStorage.setItem(TOKEN_KEY, token); // Token'ı sekmeye özel depoya yazar
}

function clearToken() { // Çıkışta veya oturum düşünce token'ı siler
  sessionStorage.removeItem(TOKEN_KEY); // Token'ı depodan kaldırır
}

// Backend'in hata cevabından ekranda gösterilecek Türkçe mesajı seçer.
function errorMessage(status, data) { // status: HTTP kodu, data: cevabın JSON gövdesi
  if (data && typeof data.detail === "string") return data.detail; // Backend'in Türkçe mesajı varsa onu kullan
  if (status === 422) return "Girilen bilgileri kontrol edin."; // Buraya gelen 422'de detail İngilizce bir liste, onu göstermeyiz
  return "Bir hata oluştu (" + status + ")."; // Mesaj yoksa genel bir hata yaz
}

// Token'lı istek atar. Başarılıysa JSON'u döndürür, değilse Türkçe mesajlı Error fırlatır.
// Örnek: await apiRequest("/api/users", { method: "POST", json: { ... } })
async function apiRequest(path, options = {}) { // path: adres, options: method, json, formData, file
  const headers = {}; // İsteğin başlıklarını burada toplarız
  const token = getToken(); // Kayıtlı token'ı al
  if (token) headers["Authorization"] = "Bearer " + token; // Token varsa backend'e kimliğimizi bildir

  let body; // İstek gövdesi (GET isteklerinde boş kalır)
  if (options.json !== undefined) { // Gönderilecek bir JSON verisi var mı?
    headers["Content-Type"] = "application/json"; // Backend'e gövdenin JSON olduğunu söyle
    body = JSON.stringify(options.json); // JavaScript nesnesini JSON metnine çevir
  }
  if (options.formData) body = options.formData; // Dosya yükleme: Content-Type'ı tarayıcı kendisi ekler

  let response; // Sunucunun cevabı
  try {
    response = await fetch(path, { method: options.method || "GET", headers, body }); // İsteği gönder (yöntem verilmemişse GET)
  } catch { // fetch yalnızca ağ hatasında (sunucu kapalı vb.) hata fırlatır
    throw new Error("Sunucuya ulaşılamadı."); // Kullanıcıya Türkçe mesaj
  }

  if (response.status === 401) { // 401: token yok, geçersiz ya da süresi dolmuş
    clearToken(); // Geçersiz token'ı sil
    window.location.href = "/"; // Giriş sayfasına yönlendir
    throw new Error("Oturum açın."); // Sayfadaki kodun devam etmesini durdur
  }

  if (response.status === 204) return null; // 204: başarılı ama gövde yok (ör. şifre sıfırlama)

  if (options.file && response.ok) return response.blob(); // Dosya istendi: JSON değil, dosyanın kendisi

  const data = await response.json().catch(() => null); // Gövdeyi JSON olarak oku; okunamazsa null
  if (!response.ok) throw new Error(errorMessage(response.status, data)); // 2xx değilse Türkçe mesajlı hata fırlat
  return data; // Başarılı: gelen veriyi sayfaya ver
}

// Dosyayı token'la alıp indirir. Düz bağlantı (<a href>) token göndermediği için 401 alırdı.
async function downloadFile(path, filename) { // filename: bilgisayara kaydedilecek ad
  const blob = await apiRequest(path, { file: true }); // Dosyanın içeriği
  const link = document.createElement("a"); // Görünmeyen geçici bir bağlantı
  link.href = URL.createObjectURL(blob); // İçeriği gösteren geçici adres
  link.download = filename; // "Aç" değil "bu adla indir"
  link.click(); // Kullanıcı tıklamış gibi indirmeyi başlat
  URL.revokeObjectURL(link.href); // Geçici adresi bırak
}
