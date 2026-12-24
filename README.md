# Teknoloji Mağazası Veritabanı Yönetim Sistemi

Bir teknoloji mağazasının ürün, müşteri, kampanya ve satış işlemlerini yöneten web uygulaması.
İş kurallarının önemli bir kısmı veritabanında; stok düşme, silinen kayıtların arşivlenmesi ve
satış tutarının hesaplanması trigger'larla yapılıyor. Uygulama katmanı bu kuralları ekrana ve
API'ye taşıyor.

**Teknolojiler:** SQL Server · Python (FastAPI, pyodbc) · HTML / CSS / JavaScript

---

## İçindekiler

- [Özellikler](#özellikler)
- [Mimari](#mimari)
- [Veritabanı](#veritabanı)
- [Roller ve yetkiler](#roller-ve-yetkiler)
- [Klasör yapısı](#klasör-yapısı)
- [Kurulum](#kurulum)
- [Kullanım](#kullanım)

---

## Özellikler

| Alan | Neler yapılabiliyor? |
|---|---|
| Satış | Sepetle çok ürünlü satış, kampanya indiriminin otomatik uygulanması, tarih ve müşteriye göre satış listesi, satış detayı |
| Katalog | Ürün, kategori, marka ve kampanya ekleme / düzenleme / silme; kampanyaya ürün bağlama |
| Müşteri | Birden çok telefonlu müşteri kaydı, ad / soyad ile arama |
| Arşiv | Silinen ürün ve müşteriler, silen kullanıcı ve tarihle birlikte arşivde tutulur |
| Raporlar | 5 rapor (müşteri, ürün, satış, kritik stok, kampanyalı ürünler); ekranda görüntüleme, PDF ve Excel olarak indirme |
| İçe / dışa aktarma | Müşteri ve ürünleri CSV dosyasından yükleme (satır satır doğrulama, hata varsa hiçbir kayıt eklenmez), CSV / Excel olarak dışa aktarma |
| Kullanıcılar | JWT ile giriş, rol bazlı yetki, kullanıcı ekleme, pasifleştirme, şifre sıfırlama |
| Yedekleme | Arayüzden veritabanı yedeği alma ve yedekten dönme (dönmeden önce otomatik güvenlik yedeği) |

---

## Mimari

Uygulama üç katmandan oluşuyor. Tarayıcı veritabanına hiçbir zaman doğrudan bağlanmıyor; bütün
istekler yetki kontrolünden geçerek API üzerinden ilerliyor.

```
┌──────────────────────────┐      HTTP / JSON       ┌──────────────────────────┐      pyodbc       ┌──────────────────────────┐
│        Ön yüz            │  ───────────────────►  │      Backend (FastAPI)   │  ──────────────►  │        SQL Server        │
│  HTML · CSS · JavaScript │  Authorization: Bearer │  routers → services →    │   parametreli     │  13 tablo · 5 trigger    │
│  14 sayfa, framework yok │  ◄───────────────────  │  repositories            │   sorgular        │  3 procedure · 2 view    │
└──────────────────────────┘                        └──────────────────────────┘                   └──────────────────────────┘
```

Sayfalar ve API aynı sunucudan (Uvicorn, `127.0.0.1:8000`) sunuluyor; ayrı bir web sunucusu yok.

### Backend katmanları

| Katman | Klasör | Görevi |
|---|---|---|
| Router | `app/backend/routers` | HTTP adresleri, yetki kontrolü (`Depends(require_permission(...))`), cevap biçimi |
| Şema | `app/backend/schemas` | Gelen ve giden verinin Pydantic ile doğrulanması |
| Servis | `app/backend/services` | İş kuralları: indirim hesabı, dosya içe aktarma, PDF / Excel üretimi, yedekleme |
| Repository | `app/backend/repositories` | SQL sorguları; procedure ve view çağrıları |

Ortak dosyalar:
- `database.py`: bağlantı ve transaction yönetimi (otomatik commit kapalı; satışta başlık ve satırlar tek transaction'da yazılır)
- `security.py`: bcrypt ile şifre özeti, JWT üretme ve çözme
- `dependencies.py`: giriş yapan kullanıcıyı bulma, yetki kontrolü

### Bir isteğin yolu: satış

```
"Satışı Tamamla"  →  POST /api/sales  { MusteriID, OdemeTipi, Satirlar: [{UrunID, Adet}] }
   │                    Fiyat gönderilmez; birim fiyatı ve kampanya indirimini backend belirler
   ▼
routers/sales.py   →  yetki kontrolü (EklemeYetkisi) → indirimli fiyat hesabı
   ▼
INSERT Satis + INSERT SatisDetay  (tek transaction)
   ▼
trg_SatisDetay_Ekle  →  stoğu düşer, satış toplamını hesaplar
                        stok yetmezse hata → transaction geri alınır → 409 "Yetersiz stok."
```

### Ön yüz

- Her sayfa bir HTML dosyası ve ona ait bir JavaScript dosyasından oluşuyor.
- `api.js`: bütün istekler buradan geçiyor; token ekleme, oturum düşünce giriş sayfasına yönlendirme, Türkçe hata mesajları.
- `layout.js`: ortak menü, yetkiye göre buton gösterme, 10'arlı sayfalama gibi tüm sayfaların kullandığı yardımcılar.
- Butonları yetkiye göre gizlemek yalnızca kolaylık için; asıl yetki kontrolü backend'de yapılıyor.

---

## Veritabanı

![ER diyagramı](docs/er/ER_diyagram%C4%B1.jpeg)

### Tablolar

| Grup | Tablolar |
|---|---|
| Kullanıcı ve yetki | `Rol`, `Kullanici` |
| Katalog | `Kategori`, `Marka`, `Urun`, `Kampanya`, `UrunKampanya` |
| Müşteri | `Musteri`, `MusteriTelefon` |
| Satış | `Satis`, `SatisDetay` |
| Arşiv | `SilinmisUrunKayitlari`, `SilinmisMusteriKayitlari` |

Bütünlük kuralları birincil / yabancı anahtar, `CHECK` ve `UNIQUE` kısıtlarıyla veritabanında
tanımlı. `02_indexler.sql` içinde 12 index var: 10'u yabancı anahtar, arama ve tarih sorgularını
hızlandırıyor, 2'si (`UX_Musteri_Email`, `UX_MusteriTelefon_Telefon`) aynı e-posta ya da telefonun
iki müşteriye yazılmasını engelliyor.

### Trigger'lar

| Trigger | Türü | Görevi |
|---|---|---|
| `trg_SatisDetay_Ekle` | FOR INSERT | Stoğu düşer, satış toplamını hesaplar; stok yetmezse satışı engeller |
| `trg_Urun_Sil` | INSTEAD OF DELETE | Satışı olan ürünün silinmesini engeller; diğerlerini arşive yazıp siler |
| `trg_Musteri_Sil` | INSTEAD OF DELETE | Satışı olan müşterinin silinmesini engeller; diğerlerini telefonlarıyla arşive yazıp siler |
| `trg_SatisDetay_Guncelle` | AFTER UPDATE | Adet / fiyat değişikliğini stoğa ve satış toplamına yansıtır |
| `trg_SatisDetay_Sil` | AFTER DELETE | Silinen satırın adedini stoğa iade eder, satış toplamını düşürür |

### Procedure ve view'lar

| Nesne | Kullanıldığı yer |
|---|---|
| `usp_MusteriAra` | Müşteri arama ve müşteri raporu |
| `usp_UrunAra` | Ürün arama ve ürün raporu |
| `usp_SatisRaporu` | Satış listesi ve satış raporu |
| `vw_KritikStok` | Stoğu 5 ve altına düşen ürünler raporu |
| `vw_KampanyaliUrunler` | Bugün kampanyada olan ürünler raporu |

---

## Roller ve yetkiler

| Rol | Okuma | Ekleme | Güncelleme | Silme | Yönetim (kullanıcı, yetki, yedek) |
|---|:-:|:-:|:-:|:-:|:-:|
| Admin | ✓ | ✓ | ✓ | ✓ | ✓ |
| Calisan | ✓ | ✓ | ✓ | – | – |
| Goruntuleyici | ✓ | – | – | – | – |

Rollerin dört yetkisi Admin tarafından **Yetkiler** sayfasından değiştirilebilir. Yetkiler her
istekte veritabanından okunduğu için değişiklik yeniden giriş gerektirmeden geçerli olur.

---

## Klasör yapısı

```
├── app/
│   ├── backend/              FastAPI uygulaması
│   │   ├── main.py           Uygulamanın giriş noktası (router'lar, statik dosyalar)
│   │   ├── routers/          HTTP adresleri (13 router)
│   │   ├── schemas/          Pydantic modelleri
│   │   ├── services/         İş kuralları
│   │   └── repositories/     SQL sorguları
│   └── frontend/             HTML sayfaları, css/, js/
├── db/
│   ├── 00_veritabani_olustur.sql
│   ├── 01_tablolar/          13 tablo
│   ├── 02_indexler.sql
│   ├── 03_triggers/          5 trigger
│   ├── 04_procedureler/      3 stored procedure
│   ├── 05_viewlar/           2 view
│   ├── 06_referans_veri.sql  Roller
│   ├── 07_ornek_veri.sql     Demo verisi
│   ├── guncelleme/           db_guncelle.py'nin kullandığı betik
│   └── testler/              Kısıt, trigger ve procedure testleri
├── docs/                     Sunum rehberi, ER diyagramı, şema, örnek içe aktarma dosyaları, örnek raporlar
├── scripts/
│   ├── db_kur.py             Veritabanını sıfırdan kurar
│   ├── db_guncelle.py        Kurulu veritabanını kayıtları koruyarak günceller
│   └── create_admin.py       İlk kullanıcıyı oluşturur
├── requirements.txt
└── .env.example
```

---

## Kurulum

**Gerekenler:** Windows, SQL Server (Express yeterli), ODBC Driver 18 for SQL Server, Python 3.10+

### 1. Ortamı hazırla

Proje ana klasöründe:

```powershell
python -m venv venv
venv\Scripts\activate
pip install -r requirements.txt
copy .env.example .env
```

### 2. `.env` dosyasını doldur

`.env` dosyasını Not Defteri ya da VS Code ile açın. Değerler tırnaksız yazılır, `=` işaretinin
iki yanında boşluk olmaz. Bu dosya Git'e gönderilmez; her ekip üyesi kendi bilgisayarında ayrıca
oluşturur.

| Anahtar | Ne yazılır? |
|---|---|
| `DB_SERVER` | SQL Server'ın adı (aşağıda) |
| `DB_NAME` | `TeknolojiMagazasi` (değiştirmeyin) |
| `DB_DRIVER` | `ODBC Driver 18 for SQL Server` (değiştirmeyin) |
| `JWT_SECRET` | Kendi ürettiğiniz rastgele anahtar (aşağıda) |
| `JWT_EXPIRE_MINUTES` | Oturum süresi, dakika (`60`) |
| `BACKUP_DIR` | Yedeklerin yazılacağı klasör (aşağıda) |

#### DB_SERVER: sunucu adını bulmak

SSMS'i açın. Açılışta gelen **Connect to Server** penceresindeki **Server name** kutusunda yazanı
`.env`'e aynen yazın.

| SSMS'te görünen | `.env`'e yazılan |
|---|---|
| `localhost` veya bilgisayar adı (ör. `DESKTOP-AB12`) | `DB_SERVER=localhost` |
| `localhost\SQLEXPRESS` veya `DESKTOP-AB12\SQLEXPRESS` | `DB_SERVER=localhost\SQLEXPRESS` |

SSMS'te emin olamazsanız PowerShell'de `Get-Service MSSQL*` komutunu çalıştırın.
`MSSQLSERVER` görünüyorsa `localhost`, `MSSQL$SQLEXPRESS` görünüyorsa `localhost\SQLEXPRESS` yazın.
Bağlantı Windows kullanıcınızla yapılır; kullanıcı adı ve şifre gerekmez.

ODBC sürücüsünün kurulu olup olmadığını görmek için:

```powershell
Get-OdbcDriver -Name "ODBC Driver 18*"
```

Sonuç boşsa Microsoft'un sitesinden **ODBC Driver 18 for SQL Server**'ı indirip kurun.

#### JWT_SECRET: anahtar üretmek

Giriş token'larını imzalayan gizli anahtardır. Ezberlenecek ya da elle uydurulacak bir şifre
değildir; bilgisayara rastgele ürettirilir.

1. VS Code'da **Terminal → New Terminal** ile bir PowerShell penceresi açın (proje klasöründe
   olmanız yeterli).
2. Şu komutu yapıştırıp Enter'a basın:

   ```powershell
   python -c "import secrets; print(secrets.token_urlsafe(48))"
   ```

3. Ekrana 64 karakterlik rastgele bir metin yazılır. Komut her çalıştırıldığında farklı bir metin
   üretir. Örnek:

   ```
   kX9vQ2mT7rLp4ZcN8wYb1HsD6fJgA3uE0iRoVtKyMn5qWxBzCe-_PlS7dFhGjU2a
   ```

4. `.env` dosyasında `JWT_SECRET=` satırındaki örnek metni (`buraya-uzun-rastgele-bir-metin`)
   **tamamen silin** ve yerine kendi ürettiğiniz metni yapıştırın. Satırın son hâli şöyle olur:

   ```
   JWT_SECRET=kX9vQ2mT7rLp4ZcN8wYb1HsD6fJgA3uE0iRoVtKyMn5qWxBzCe-_PlS7dFhGjU2a
   ```

   Tırnak ve boşluk eklemeyin.

> ⚠️ Yukarıdaki örnek metni kopyalamayın; herkes kendi anahtarını üretir. Anahtar kimseyle
> paylaşılmaz ve Git'e gönderilmez: bu metni bilen biri sahte giriş token'ı üretebilir.

`JWT_SECRET` satırı boş kalırsa uygulama açılmaz ve `.env dosyasinda JWT_SECRET tanimli degil.`
hatası verir. Anahtar sonradan değiştirilirse, o an açık olan oturumlar düşer; yeniden giriş
yapmak yeterlidir.

#### BACKUP_DIR: yedek klasörü

Varsayılan `C:\ProjeYedek` çoğu bilgisayarda olduğu gibi kullanılabilir. Klasör yoksa ilk yedekte
uygulama tarafından oluşturulur.

Yedek dosyasını uygulama değil, **SQL Server servisi** yazar. Bu yüzden Masaüstü ya da Belgeler
gibi kişisel klasörleri seçmeyin; servisin bunlara erişimi yoktur. `C:\` altındaki bir klasör
genellikle sorunsuz çalışır.

**Yedekleme** sayfasında `Operating system error 5 (Access is denied)` hatası çıkarsa servise
klasörde yazma izni verin:

1. Klasöre sağ tıklayın → **Özellikler** → **Güvenlik** → **Düzenle** → **Ekle**.
2. Ad olarak `NT Service\MSSQLSERVER` yazın (Express kullanıyorsanız `NT Service\MSSQL$SQLEXPRESS`),
   **Adları Denetle** → **Tamam**.
3. Eklenen hesap için **Değiştir** kutusunu işaretleyip **Tamam**'a basın.

### 3. Veritabanını kur

```powershell
python scripts/db_kur.py
```

`db/` altındaki dosyaları numara sırasıyla çalıştırır: veritabanı, tablolar, index'ler, trigger'lar,
procedure'ler, view'lar, roller ve örnek veri.

> ⚠️ Var olan `TeknolojiMagazasi` veritabanını silip yeniden oluşturur.

Veritabanı zaten kuruluysa ve içindeki kayıtlar (kullanıcılar, satışlar vb.) korunacaksa bunun yerine:

```powershell
python scripts/db_guncelle.py
```

Yalnızca trigger, procedure ve view'lar yenilenir; tablolara ve kayıtlara
dokunulmaz. Eski sürümden alınmış bir yedeğe dönülürse bu betik bir kez daha çalıştırılmalıdır.

### 4. İlk kullanıcıyı oluştur

```powershell
python scripts/create_admin.py
```

Kullanıcı adı, rol ve şifre sorulur. Şifre ekranda görünmez, veritabanına bcrypt özeti olarak yazılır.

### 5. Uygulamayı başlat

```powershell
cd app\backend
uvicorn main:app --reload
```

---

## Kullanım

| Adres | İçerik |
|---|---|
| http://127.0.0.1:8000 | Uygulama (giriş sayfası) |
| http://127.0.0.1:8000/docs | API belgeleri (Swagger); adresler buradan doğrudan denenebilir |

İçe aktarmayı denemek için örnek dosyalar `docs/ornek_dosyalar/` klasöründe. Veritabanı testleri
`db/testler/` altındaki betikler SSMS'te çalıştırılarak denenebilir.

---

<p align="center">
Bu proje <b>Veritabanı Yönetim Sistemleri</b> dersi kapsamında hazırlanmıştır.
</p>
