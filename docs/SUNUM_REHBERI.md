# Sunum Rehberi: hangi kod hangi slayttan geliyor?

Tablolar, sütunlar, ilişkiler ve örnek kayıtlar değişmedi (13 tablo). Bu yüzden ER diyagramı ve şema aynen geçerli.

## 1. Trigger'lar (`db/03_triggers`)

| Trigger | Tür | Ne yapıyor? | Slayt |
|---|---|---|---|
| `trg_SatisDetay_Ekle` | FOR INSERT | Stok yetmiyorsa geri alır; yetiyorsa stoğu düşürür, toplamı hesaplar | Triggers 11 (stokAzalt), 13 |
| `trg_Urun_Sil` | INSTEAD OF DELETE | Satışı olan ürünü sildirmez; diğerini arşive yazıp siler | Triggers 3, 16, 22 (silinen siparişler uygulaması) |
| `trg_Musteri_Sil` | INSTEAD OF DELETE | Aynısı, müşteri ve telefonları için | Triggers 3, 16, 22 |
| `trg_SatisDetay_Guncelle` | AFTER UPDATE | Yeni stok = stok + eski adet − yeni adet | Triggers 7, 14 |
| `trg_SatisDetay_Sil` | AFTER DELETE | Silinen adedi stoğa geri ekler | Triggers 6, 12 |

**Kural kontrolü yapan dördünde aynı kalıp var** (`trg_SatisDetay_Sil` kontrol yapmaz)**:** `IF EXISTS (kural bozuldu mu?)` → `ROLLBACK` + `RAISERROR` + `RETURN`. Bozulmadıysa `UPDATE` / `INSERT` / `DELETE`.

## 2. Stored procedure'ler (`db/04_procedureler`)

| Procedure | Aranan | Slayt |
|---|---|---|
| `usp_MusteriAra` | Ad, soyad ya da ikisi | Stored Procedures 12 (LIKE @harf+'%'), 15 (ISNULL) |
| `usp_UrunAra` | Ürün adı, kategori, marka | Stored Procedures 14, 15; DML-3 14 (INNER JOIN) |
| `usp_SatisRaporu` | Tarih aralığı, müşteri adı | Stored Procedures 14, 20 (RAISERROR + RETURN); DML-3 alt sorgular |

**Parametre boş bırakılınca ne oluyor?** `Ad LIKE ISNULL(@Ad, '') + '%'` ifadesi `LIKE '%'` olur ve herkes gelir. `KategoriID = ISNULL(@KategoriID, KategoriID)` sütunu kendisiyle karşılaştırır, yani her satırda doğrudur.

## 3. View, index, örnek veri

| Nesne | Slayt |
|---|---|
| `vw_KritikStok`, `vw_KampanyaliUrunler` | Views 3, 5 (view içinde ORDER BY olmaz) |
| `02_indexler.sql` | Indexes 15, 16 |
| Tablolardaki PK, FK, CHECK, DEFAULT, UNIQUE, IDENTITY | DDL 5–11 |
| `07_ornek_veri.sql` | DML-1 2–4 (INSERT); DML-2 12 (DATEADD) |

## 4. Neyi neyle değiştirdik?

| Eskiden (slaytta yok) | Şimdi |
|---|---|
| `THROW 50001`, `@@TRANCOUNT` | `RAISERROR` + `ROLLBACK` |
| Trigger içinde tablo değişkenleri, `UPDATE(sütun)` | `SUM` kullanan alt sorgular, `inserted` / `deleted` LEFT JOIN |
| `SESSION_CONTEXT` (silen kullanıcı) | Silmeden sonra backend'in yaptığı basit bir `UPDATE` |
| `OUTER APPLY`, `OPTION (RECOMPILE)`, iç içe `REPLACE` | Alt sorgu, `LIKE`, `ISNULL` |
| `CREATE OR ALTER`, `SYSDATETIME()` | `CREATE`, `GETDATE()` |
| Örnek veride JOIN'li ekleme, `SCOPE_IDENTITY`, `XACT_ABORT` | Düz `INSERT ... VALUES` |

**Davranıştaki tek fark:** Arama kutusuna `%` veya `_` yazılırsa artık joker karakter sayılır.

## 5. Slaytlarda olmayan ama kalan şeyler

Bunlar sorulabilir; cevabınız hazır olsun.

| Ne? | Neden var? |
|---|---|
| `BACKUP` / `RESTORE DATABASE`, `SINGLE_USER` | Ödevin 9. maddesi (Yedekle / Yedekten Dön). `SINGLE_USER` diğer bağlantıları kapatır; yoksa RESTORE çalışmaz |
| `STRING_AGG(Telefon, ', ')` | SQL Server'ın hazır gruplama fonksiyonu. `SUM` sayıları toplar, bu ise metinleri virgülle birleştirir. Bir müşterinin birden çok telefonu tek sütunda görünsün diye (`usp_MusteriAra`, `trg_Musteri_Sil`). SQL Server 2017 ve sonrası gerekir |
| `UX_Musteri_Email` index'indeki `WHERE Email IS NOT NULL` | UNIQUE index slaytta var (Indexes 15, 16), `WHERE` kısmı yok. Normal UNIQUE index tek bir NULL'a izin verir; `WHERE` sayesinde e-postası olmayan birden çok müşteri kaydedilebilir |
| Dış sorguya bağlı alt sorgu (`WHERE i.UrunID = Urun.UrunID`) | Her ürün için kendi adet toplamını bulur |
| `SUSER_SNAME()` | SQL Server'a bağlanan kullanıcının adı; SSMS'ten silme yapılırsa arşive bu yazılır |
| `N'...'` | NVARCHAR metin. Türkçe harfler (ş, ğ, ı) bozulmasın diye |
| `OUTPUT INSERTED` (Python tarafı) | Yeni eklenen kaydın IDENTITY numarasını alır |
| bcrypt, JWT (Python tarafı) | bcrypt şifreyi açık metin saklamamak için; JWT giriş yapan kullanıcıyı her istekte tanımak için |
| `TRY...CATCH` (yalnızca `db/testler`) | Slaytlarda araştırma konusu (Programlama Yapıları 13) |

## 6. SSMS'te gösterilebilecek örnekler

Örnek veriyle yeni kurulmuş veritabanına göredir. `BEGIN TRAN ... ROLLBACK` sayesinde veriler değişmez.

```sql
USE TeknolojiMagazasi;

-- Procedure ve view
EXEC usp_MusteriAra 'Ay';               -- Ayşe, Ayten
EXEC usp_UrunAra 'Galaxy';              -- 5 ürün
SELECT * FROM vw_KritikStok;            -- 4 ürün

-- FOR INSERT: stok düşer (Xiaomi 14, UrunID 6: 10 -> 8)
BEGIN TRAN;
SELECT StokAdedi FROM Urun WHERE UrunID = 6;
INSERT INTO SatisDetay VALUES (1, 6, 2, 34999);
SELECT StokAdedi FROM Urun WHERE UrunID = 6;
ROLLBACK;

-- INSTEAD OF DELETE: ürün arşive yazılır (Galaxy Tab S9 FE, UrunID 12)
BEGIN TRAN;
DELETE FROM Urun WHERE UrunID = 12;
SELECT * FROM SilinmisUrunKayitlari;
ROLLBACK;
```

Hata mesajlarını göstermek için (her birini tek başına seçip çalıştırın; trigger işlemi kendisi geri alır):

```sql
INSERT INTO SatisDetay VALUES (1, 6, 999, 34999);   -- Yetersiz stok.
```
```sql
DELETE FROM Urun WHERE UrunID = 1;                  -- Satışı olan ürün silinemez.
```
