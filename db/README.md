# Veritabanı bağlama rehberi

## Hangi dosyayı kullanacağım?

| Dosya | Hedef |
|---|---|
| `schema.sql` | **MySQL 8 / MariaDB 10.5+** |
| `schema-mssql.sql` | **MS SQL Server 2016+** (STRING_AGG için 2017+) |

İkisi aynı yapıyı kurar, tablo ve kolon adları birebir aynıdır — HTML'deki
veritabanı yorumları her ikisi için de geçerli. Sadece söz dizimi farklıdır.

### MS SQL sürümünde farklı olan noktalar

- `INT UNSIGNED AUTO_INCREMENT` → `INT IDENTITY(1,1)` (unsigned yok)
- `ENUM(...)` → `NVARCHAR` + `CHECK` kısıtı
- `TINYINT(1)` → `BIT`
- `TIMESTAMP ... ON UPDATE CURRENT_TIMESTAMP` → `DATETIME2(0)` + `AFTER UPDATE` trigger
  (MS SQL'de `TIMESTAMP` tarih değil, satır sürümüdür — karıştırmayın)
- `TEXT` / `LONGTEXT` / `JSON` → `NVARCHAR(MAX)` (JSON alanlarına `ISJSON()` kontrolü)
- Tablo içi `INDEX` → ayrı `CREATE INDEX`
- `FULLTEXT KEY` → `CREATE FULLTEXT INDEX` (Full-Text Search bileşeni gerekir;
  kurulu değilse aramada `LIKE` kullanın — sorgu örneği dosyada)
- `LIMIT 9 OFFSET 18` → `OFFSET 18 ROWS FETCH NEXT 9 ROWS ONLY`
- `LIMIT 3` → `SELECT TOP (3)`
- `GROUP_CONCAT` → `STRING_AGG` (2016'da `FOR XML PATH`)
- `NOW()` → `SYSUTCDATETIME()`
- `menu_items.parent_id` self-FK'sinde `ON DELETE CASCADE` **kullanılamaz** —
  MS SQL kendine referans veren cascade'i reddeder, `NO ACTION` bırakıldı.
  Alt menüleri silmeyi uygulama tarafında halledin.
- Türkçe karakterler için tüm metin alanları `NVARCHAR`, sabitler `N'...'` önekli.
- Açık `id` yazılan seed'lerde `SET IDENTITY_INSERT ... ON/OFF` kullanılır.


`schema.sql` içindeki tabloların HTML'de tam olarak nereye bağlanacağı.
Her HTML dosyasında ilgili bölümün üstünde şu şekilde yorum bloğu var:

```html
<!-- ══════════ VERİTABANI ══════════
     Tablo : services
     Sorgu : SELECT * FROM services WHERE is_active=1 ORDER BY sort_order;
     Alanlar: title, excerpt, icon_svg, slug
     ═══════════════════════════════ -->
```

Bu yorumu silip yerine döngünüzü koyun. Aşağıdaki tablo hangi dosyada hangi
tablonun beklendiğini gösterir.

| Sayfa | Bölüm | Tablo | Alanlar |
|---|---|---|---|
| Tümü | header menü + dropdown | `menu_items` | `label, description, icon_svg, url, parent_id, sort_order` |
| Tümü | footer + sosyal + iletişim | `settings` | `setting_key / setting_value` |
| Tümü | alt CTA bandı | `settings` | `cta_title, cta_text, cta_button_label, cta_button_url` |
| `index.html` | hero | `pages` (slug=`home`) | `hero_title, hero_subtitle, hero_image, hero_button_*` |
| `index.html` | "Our impact" sayaçları | `stats` | `label, value, suffix` |
| `index.html` | 3 hizmet kartı | `services` | `title, excerpt, icon_svg, slug` |
| `index.html` | logo şeridi | `clients` | `name, logo_path` (`is_featured=1`) |
| `values.html` | 3 değer kartı | `core_values` | `title, description, icon_svg` |
| `values.html` | metin bloğu | `pages` (slug=`values`) | `body` |
| `manpower-team.html` | sayaçlar | `stats` | `label, value, suffix` |
| `manpower-team.html` | kişi kartları | `team_members` + `departments` | `full_name, position, photo` |
| `marmaris.html` | metin + liste | `pages` (slug=`marmaris`) | `body` |
| `marmaris.html` | harita | `settings` | `map_embed` |
| `references.html` | logo ızgarası | `clients` | `name, logo_path, website` |
| `references.html` | proje kartları | `projects` | `title, summary, client_id, completed_at` |
| `maintenance-repair.html` `ship-construction.html` `ship-supply.html` | başlık + metin | `services` (slug ile) | `title, body, hero_image` |
| ↑ aynı sayfalar | madde listesi | `service_items` | `label, sort_order` |
| ↑ aynı sayfalar | "How a job runs" | `service_steps` | `step_no, title, description` |
| `blog.html` | yazı kartları | `posts` + `categories` | `title, excerpt, cover_image, published_at` |
| `contact.html` | "Get a quote" formu | `quote_requests` (INSERT) | aşağıdaki eşleşmeye bakın |
| `contact.html` | hizmet `<select>` | `services` (SELECT) | `id, title` |
| `contact.html` | "Careers" formu | `job_applications` (INSERT) | aşağıdaki eşleşmeye bakın |
| `contact.html` | pozisyon `<select>` | `job_openings` (SELECT) | `id, title` |
| `contact.html` | adres/telefon | `settings` | `address, site_phone, emergency_phone, site_email` |

## Form alanı → sütun eşleşmesi

**Get a quote** (`contact.html` içindeki ilk form)

| `name` özniteliği | Sütun |
|---|---|
| `company` | `quote_requests.company` |
| `contact_name` | `quote_requests.contact_name` |
| `email` | `quote_requests.email` |
| `phone` | `quote_requests.phone` |
| `vessel_name` | `quote_requests.vessel_name` |
| `location` | `quote_requests.location` |
| `service_id` | `quote_requests.service_id` (FK → `services.id`) |
| `message` | `quote_requests.message` |

**Careers** (ikinci form)

| `name` özniteliği | Sütun |
|---|---|
| `full_name` | `job_applications.full_name` |
| `email` | `job_applications.email` |
| `phone` | `job_applications.phone` |
| `experience_years` | `job_applications.experience_years` |
| `position` | `job_applications.position` / `job_opening_id` |
| `cv` (dosya) | `/uploads/cv/` altına kaydet → `job_applications.cv_path` |
| `note` | `job_applications.note` |

## Formları çalışır hale getirmek

1. `<form ... action="" data-demo>` → `action="/api/quote"` yapın ve `data-demo` özniteliğini **silin**
   (bu öznitelik `assets/js/main.js` içindeki demo engelini tetikliyor).
2. CV formuna `enctype="multipart/form-data"` ekleyin.
3. Sunucu tarafında mutlaka: CSRF token, honeypot veya reCAPTCHA, dosya tipi/boyut kontrolü,
   prepared statement (SQL injection), `htmlspecialchars` (XSS).
4. Yeni kayıt gelince `settings.site_email` adresine bildirim maili gönderin.

## Kurulum

```bash
mysql -u root -p < db/schema.sql
```

Şema `seafort` veritabanını oluşturur, tabloları kurar ve mevcut site içeriğini
başlangıç verisi olarak ekler. `users` tablosu boştur — ilk admin kaydını
`password_hash()` ile üretilmiş şifreyle siz ekleyin.
