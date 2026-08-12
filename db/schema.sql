-- ═══════════════════════════════════════════════════════════════════════════════
--  SEAFORT — VERİTABANI ŞEMASI
--  MySQL 8.0 / MariaDB 10.5+   ·   InnoDB   ·   utf8mb4
--
--  KURULUM
--    mysql -u root -p < schema.sql
--
--  YAPI
--    A. Site ayarları ve menü      : settings, menu_items
--    B. Sayfalar                   : pages, page_sections
--    C. Hizmetler                  : services, service_items, service_steps
--    D. Kurumsal                   : core_values, stats, team_members, departments
--    E. Referanslar                : clients, projects
--    F. Blog                       : categories, posts, post_tags, tags
--    G. Formlar                    : quote_requests, job_openings, job_applications,
--                                    contact_messages, newsletter_subscribers
--    H. Yönetim                    : users, media, activity_log
--
--  HTML tarafında her bölümün üstünde şu şekilde yorum bırakıldı:
--    <!-- ══ VERİTABANI ══ Tablo : services   Sorgu : SELECT ... -->
--  O yorumu silip yerine PHP/Node döngünüzü koyun.
-- ═══════════════════════════════════════════════════════════════════════════════

CREATE DATABASE IF NOT EXISTS seafort
  DEFAULT CHARACTER SET utf8mb4
  DEFAULT COLLATE utf8mb4_unicode_ci;
USE seafort;

SET FOREIGN_KEY_CHECKS = 0;

-- ═══════════════════════════════════════════════════════════════════════════════
-- A. SİTE AYARLARI VE MENÜ
-- ═══════════════════════════════════════════════════════════════════════════════

-- Anahtar/değer tablosu. Footer, iletişim bilgileri, sosyal medya, CTA metinleri.
-- Kullanım: SELECT setting_key, setting_value FROM settings;  → tek dizide tut, cache'le.
DROP TABLE IF EXISTS settings;
CREATE TABLE settings (
  id             INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  setting_key    VARCHAR(64)  NOT NULL UNIQUE COMMENT 'ör. site_email',
  setting_value  TEXT             NULL        COMMENT 'değer (HTML olabilir)',
  setting_group  VARCHAR(32)  NOT NULL DEFAULT 'general'
                 COMMENT 'general | contact | social | seo | cta',
  is_public      TINYINT(1)   NOT NULL DEFAULT 1 COMMENT '0 ise sadece admin görür',
  updated_at     TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_group (setting_group)
) ENGINE=InnoDB COMMENT='Site geneli ayarlar';

INSERT INTO settings (setting_key, setting_value, setting_group) VALUES
('site_title',        'Seafort',                                                  'general'),
('site_tagline',      'Offshore-Repair and Maintenance Ship Services 24h/7days',   'general'),
('logo_header',       '/assets/img/logo-white.png',                               'general'),
('logo_footer',       '/assets/img/logo-black.png',                               'general'),
('favicon',           '/assets/img/favicon.png',                                  'general'),
('site_email',        'info@seafortservice.com',                                  'contact'),
('site_phone',        '+90 000 000 00 00',                                        'contact'),
('emergency_phone',   '+90 000 000 00 00',                                        'contact'),
('address',           'Marmaris, Muğla, Türkiye',                                 'contact'),
('working_hours',     '24 h / 7 days',                                            'contact'),
('map_embed',         '<iframe src="https://www.google.com/maps/embed?..."></iframe>', 'contact'),
('social_linkedin',   'https://linkedin.com/company/seafort-service',              'social'),
('social_youtube',    'https://www.youtube.com/@SeafortService',                   'social'),
('social_instagram',  'https://www.instagram.com/seafortservice',                  'social'),
('social_facebook',   'https://www.facebook.com/',                                 'social'),
('cta_title',         'Unrivaled Service Excellence',                              'cta'),
('cta_text',          'Reliable Service, Anytime. We know how important rig operations are...', 'cta'),
('cta_button_label',  'Get in touch',                                              'cta'),
('cta_button_url',    '/contact',                                                  'cta'),
('copyright_text',    '© Seafort. All Rights Reserved 2026',                       'general'),
('google_analytics',  '',                                                          'seo'),
('default_og_image',  '/assets/img/og-default.jpg',                                'seo');

-- Header ve footer menüleri. parent_id ile açılır menü (dropdown) kurulur.
-- Sorgu (header):
--   SELECT * FROM menu_items WHERE menu='header' AND is_active=1 ORDER BY parent_id, sort_order;
--   → PHP tarafında parent_id'ye göre ağaç kur, alt kayıtlar .sub__item olarak basılır.
DROP TABLE IF EXISTS menu_items;
CREATE TABLE menu_items (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  menu         ENUM('header','footer','mobile') NOT NULL DEFAULT 'header',
  parent_id    INT UNSIGNED     NULL COMMENT 'NULL = üst seviye; dolu ise dropdown öğesi',
  label        VARCHAR(80)  NOT NULL COMMENT 'menüde görünen yazı',
  description  VARCHAR(160)     NULL COMMENT 'dropdown içindeki küçük açıklama satırı',
  icon_svg     TEXT             NULL COMMENT 'dropdown ikonu — ham <svg> kodu',
  url          VARCHAR(255) NOT NULL COMMENT '/values gibi göreli yol',
  target       ENUM('_self','_blank') NOT NULL DEFAULT '_self',
  sort_order   SMALLINT     NOT NULL DEFAULT 0,
  is_active    TINYINT(1)   NOT NULL DEFAULT 1,
  CONSTRAINT fk_menu_parent FOREIGN KEY (parent_id) REFERENCES menu_items(id) ON DELETE CASCADE,
  INDEX idx_menu (menu, is_active, sort_order)
) ENGINE=InnoDB COMMENT='Header/footer menü ağacı';

INSERT INTO menu_items (id, menu, parent_id, label, description, url, sort_order) VALUES
(1,'header',NULL,'Home',                NULL,                              '/',                    1),
(2,'header',NULL,'About Us',            NULL,                              '/values',              2),
(3,'header',NULL,'Services',            NULL,                              '/maintenance-repair',  3),
(4,'header',NULL,'Blog',                NULL,                              '/blog',                4),
(5,'header',NULL,'Careers',             NULL,                              '/contact',             5),
(6,'header',2,   'Values',              'Kurumsal değerlerimiz',           '/values',              1),
(7,'header',2,   'Manpower & Team',     '400+ nitelikli çalışan',          '/manpower-team',       2),
(8,'header',2,   'Marmaris',            'Üs limanımız ve tesisler',        '/marmaris',            3),
(9,'header',2,   'References',          'Birlikte çalıştığımız markalar',  '/references',          4),
(10,'header',3,  'Maintenance Repair',  'Bakım, onarım ve yenileme',       '/maintenance-repair',  1),
(11,'header',3,  'Ship Construction',   'İmalat ve devreye alma',          '/ship-construction',   2),
(12,'header',3,  'Ship Supply',         'Kumanya, yedek parça, ekipman',   '/ship-supply',         3),
(20,'footer',NULL,'Maintenance Repair', NULL,                              '/maintenance-repair',  1),
(21,'footer',NULL,'Ship Construction',  NULL,                              '/ship-construction',   2),
(22,'footer',NULL,'Ship Supply',        NULL,                              '/ship-supply',         3);

-- ═══════════════════════════════════════════════════════════════════════════════
-- B. SAYFALAR
-- ═══════════════════════════════════════════════════════════════════════════════

-- Her statik sayfanın başlık/hero/SEO bilgisi burada.
-- Sorgu: SELECT * FROM pages WHERE slug='home' AND status='published' LIMIT 1;
DROP TABLE IF EXISTS pages;
CREATE TABLE pages (
  id                INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  slug              VARCHAR(100) NOT NULL UNIQUE COMMENT 'home, values, marmaris ...',
  title             VARCHAR(160) NOT NULL,
  hero_title        VARCHAR(255)     NULL COMMENT 'büyük H1 — <br> kullanılabilir',
  hero_subtitle     TEXT             NULL COMMENT 'H1 altındaki paragraf',
  hero_image        VARCHAR(255)     NULL COMMENT '/uploads/hero/... — ana sayfa arka planı',
  hero_button_label VARCHAR(60)      NULL,
  hero_button_url   VARCHAR(255)     NULL,
  body              LONGTEXT         NULL COMMENT 'zengin metin editörü içeriği (HTML)',
  meta_title        VARCHAR(180)     NULL,
  meta_description  VARCHAR(320)     NULL,
  og_image          VARCHAR(255)     NULL,
  status            ENUM('draft','published') NOT NULL DEFAULT 'published',
  sort_order        SMALLINT     NOT NULL DEFAULT 0,
  created_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at        TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_status (status)
) ENGINE=InnoDB COMMENT='Statik sayfalar';

INSERT INTO pages (slug, title, hero_title, hero_subtitle, hero_image, hero_button_label, hero_button_url, meta_title, meta_description) VALUES
('home','Home',
 'Welcome to Seafort<br>Offshore Repair and Maintenance Services',
 'At Seafort, we are proud to offer the rig market a comprehensive range of repair and upgrade solutions. Our dedication to excellence guarantees that we meet the diverse needs of our clients with unparalleled precision and quality.',
 '/uploads/hero/home.jpg','Get in touch','/contact',
 'Home - Seafort','Offshore repair and maintenance services for the rig market.'),
('values','Values','Values','The principles that decide how we work, quote and deliver.',NULL,NULL,NULL,'Values - Seafort','Seafort operating principles.'),
('manpower-team','Manpower & Team','Manpower & Team','400+ skilled employees, mobilised where and when the job needs them.',NULL,NULL,NULL,'Manpower & Team - Seafort','Seafort workforce and departments.'),
('marmaris','Marmaris','Marmaris','Our home port on the Turkish south-west coast — all-weather, 24/7.',NULL,NULL,NULL,'Marmaris - Seafort','Seafort base of operations.'),
('references','References','References','Who we collaborate with.',NULL,NULL,NULL,'References - Seafort','Brands Seafort works with.'),
('blog','Blog','Blog','News, technical notes and project updates from the yard.',NULL,NULL,NULL,'Blog - Seafort','Seafort news and technical notes.'),
('contact','Careers & Contact','Careers & Contact','Request a quote, or send us your CV.',NULL,NULL,NULL,'Careers & Contact - Seafort','Request a quote or apply to Seafort.');

-- İsteğe bağlı: bir sayfaya sürüklenip bırakılabilir bloklar eklemek isterseniz.
DROP TABLE IF EXISTS page_sections;
CREATE TABLE page_sections (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  page_id     INT UNSIGNED NOT NULL,
  section_type ENUM('text','image_text','cards','stats','logos','cta','gallery','form')
              NOT NULL DEFAULT 'text',
  eyebrow     VARCHAR(80)      NULL COMMENT 'küçük mavi üst başlık',
  title       VARCHAR(200)     NULL,
  content     LONGTEXT         NULL,
  image       VARCHAR(255)     NULL,
  extra_json  JSON             NULL COMMENT 'bloğa özel ek alanlar',
  sort_order  SMALLINT     NOT NULL DEFAULT 0,
  is_active   TINYINT(1)   NOT NULL DEFAULT 1,
  CONSTRAINT fk_section_page FOREIGN KEY (page_id) REFERENCES pages(id) ON DELETE CASCADE,
  INDEX idx_page (page_id, sort_order)
) ENGINE=InnoDB COMMENT='Sayfa içi esnek bloklar (opsiyonel)';

-- ═══════════════════════════════════════════════════════════════════════════════
-- C. HİZMETLER
-- ═══════════════════════════════════════════════════════════════════════════════

-- Ana sayfadaki 3 kart + 3 hizmet sayfası bu tablodan üretilir.
-- Sorgu (ana sayfa): SELECT * FROM services WHERE is_active=1 ORDER BY sort_order LIMIT 3;
-- Sorgu (detay)    : SELECT * FROM services WHERE slug=? AND is_active=1 LIMIT 1;
DROP TABLE IF EXISTS services;
CREATE TABLE services (
  id               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  slug             VARCHAR(100) NOT NULL UNIQUE,
  title            VARCHAR(160) NOT NULL,
  excerpt          VARCHAR(400)     NULL COMMENT 'karttaki kısa metin',
  body             LONGTEXT         NULL COMMENT 'detay sayfası içeriği',
  icon_svg         TEXT             NULL COMMENT 'kart ikonu — ham <svg>',
  hero_image       VARCHAR(255)     NULL,
  gallery_json     JSON             NULL COMMENT '["/uploads/x.jpg", ...]',
  meta_title       VARCHAR(180)     NULL,
  meta_description VARCHAR(320)     NULL,
  sort_order       SMALLINT     NOT NULL DEFAULT 0,
  is_active        TINYINT(1)   NOT NULL DEFAULT 1,
  created_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  INDEX idx_active (is_active, sort_order)
) ENGINE=InnoDB COMMENT='Hizmetler';

INSERT INTO services (id, slug, title, excerpt, sort_order) VALUES
(1,'maintenance-repair','Maintenance Repair',
 'Seafort delivers specialized maintenance and repair solutions to ensure your marine assets remain in peak condition.',1),
(2,'ship-construction','Ship Construction',
 'Seafort provides all-encompassing marine solutions to support seamless and efficient maritime operations.',2),
(3,'ship-supply','Ship Supply',
 'Seafort swiftly provides essential ship supplies to optimize your vessel''s performance.',3);

-- Hizmet sayfasındaki madde listesi (.list öğeleri)
DROP TABLE IF EXISTS service_items;
CREATE TABLE service_items (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  service_id  INT UNSIGNED NOT NULL,
  label       VARCHAR(200) NOT NULL,
  sort_order  SMALLINT     NOT NULL DEFAULT 0,
  CONSTRAINT fk_item_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE CASCADE,
  INDEX idx_service (service_id, sort_order)
) ENGINE=InnoDB COMMENT='Hizmet kapsam maddeleri';

INSERT INTO service_items (service_id, label, sort_order) VALUES
(1,'Steel renewal and structural repair',1),
(1,'Pipe fabrication, replacement and pressure testing',2),
(1,'Blasting, painting and coating',3),
(1,'Mechanical and hydraulic overhaul',4),
(1,'Underwater inspection and repair',5),
(1,'Emergency call-out, 24/7',6),
(2,'Hull and block fabrication',1),
(2,'Outfitting and system installation',2),
(2,'Welding to class-approved procedures',3),
(3,'Safety and PPE equipment',1),
(3,'Deck, engine and cabin stores',2),
(3,'Spare parts sourcing and expediting',3);

-- "How a job runs" 3 adımlı akış
DROP TABLE IF EXISTS service_steps;
CREATE TABLE service_steps (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  service_id  INT UNSIGNED     NULL COMMENT 'NULL = tüm hizmetler için ortak',
  step_no     TINYINT      NOT NULL,
  title       VARCHAR(160) NOT NULL,
  description VARCHAR(400)     NULL,
  icon_svg    TEXT             NULL,
  CONSTRAINT fk_step_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE CASCADE,
  INDEX idx_service_step (service_id, step_no)
) ENGINE=InnoDB COMMENT='Hizmet süreç adımları';

INSERT INTO service_steps (service_id, step_no, title, description) VALUES
(NULL,1,'Survey & quote','We inspect, agree the scope in writing and give you a fixed schedule.'),
(NULL,2,'Mobilise','Crew, equipment and certificates on site — usually within 24-48 hours.'),
(NULL,3,'Deliver & hand over','Daily reporting, class inspection and a complete handover file.');

-- ═══════════════════════════════════════════════════════════════════════════════
-- D. KURUMSAL
-- ═══════════════════════════════════════════════════════════════════════════════

-- Not: "values" MySQL'de ayrılmış kelimedir, tablo adı core_values.
DROP TABLE IF EXISTS core_values;
CREATE TABLE core_values (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title       VARCHAR(160) NOT NULL,
  description VARCHAR(600)     NULL,
  icon_svg    TEXT             NULL,
  sort_order  SMALLINT     NOT NULL DEFAULT 0,
  is_active   TINYINT(1)   NOT NULL DEFAULT 1
) ENGINE=InnoDB COMMENT='Kurumsal değerler (Values sayfası)';

INSERT INTO core_values (title, description, sort_order) VALUES
('Safety first','Every job starts with a risk assessment and ends with a debrief.',1),
('Quality without excuses','Certified welders, documented procedures, third-party inspection.',2),
('People we keep','Long-term crews, trained in-house.',3);

-- Ana sayfadaki "Our impact" sayaçları
DROP TABLE IF EXISTS stats;
CREATE TABLE stats (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  label       VARCHAR(120) NOT NULL COMMENT 'Customer Satisfaction',
  value       INT          NOT NULL COMMENT 'sayaç hedefi — data-to özniteliği',
  prefix      VARCHAR(8)       NULL,
  suffix      VARCHAR(8)       NULL COMMENT '% veya +',
  sort_order  SMALLINT     NOT NULL DEFAULT 0,
  is_active   TINYINT(1)   NOT NULL DEFAULT 1
) ENGINE=InnoDB COMMENT='Sayaçlar';

INSERT INTO stats (label, value, suffix, sort_order) VALUES
('Customer Satisfaction',100,'%',1),
('Customers Worldwide',20,'+',2),
('Skilled Employees',400,'+',3),
('Years of Marine Experience',25,'+',4);

DROP TABLE IF EXISTS departments;
CREATE TABLE departments (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name       VARCHAR(120) NOT NULL,
  slug       VARCHAR(120) NOT NULL UNIQUE,
  sort_order SMALLINT     NOT NULL DEFAULT 0
) ENGINE=InnoDB COMMENT='Departmanlar';

INSERT INTO departments (name, slug, sort_order) VALUES
('Management','management',1),('Operations','operations',2),
('Welding & Fabrication','welding',3),('Diving','diving',4),
('QHSE','qhse',5),('Procurement','procurement',6);

-- Manpower & Team sayfasındaki kişi kartları
-- Sorgu: SELECT t.*, d.name AS department FROM team_members t
--        LEFT JOIN departments d ON d.id=t.department_id
--        WHERE t.is_active=1 ORDER BY t.sort_order;
DROP TABLE IF EXISTS team_members;
CREATE TABLE team_members (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  full_name     VARCHAR(160) NOT NULL,
  position      VARCHAR(160)     NULL,
  department_id INT UNSIGNED     NULL,
  photo         VARCHAR(255)     NULL COMMENT '/uploads/team/... — 4:5 oran önerilir',
  bio           TEXT             NULL,
  email         VARCHAR(160)     NULL,
  linkedin      VARCHAR(255)     NULL,
  sort_order    SMALLINT     NOT NULL DEFAULT 0,
  is_active     TINYINT(1)   NOT NULL DEFAULT 1,
  CONSTRAINT fk_member_dept FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL,
  INDEX idx_active_member (is_active, sort_order)
) ENGINE=InnoDB COMMENT='Ekip üyeleri';

-- ═══════════════════════════════════════════════════════════════════════════════
-- E. REFERANSLAR VE PROJELER
-- ═══════════════════════════════════════════════════════════════════════════════

-- Ana sayfadaki logo şeridi + References sayfasındaki ızgara
-- Sorgu: SELECT * FROM clients WHERE is_active=1 ORDER BY sort_order;
DROP TABLE IF EXISTS clients;
CREATE TABLE clients (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name        VARCHAR(160) NOT NULL,
  logo_path   VARCHAR(255) NOT NULL COMMENT '/uploads/clients/xxx.png — şeffaf PNG, yükseklik ~120px',
  website     VARCHAR(255)     NULL,
  sector      VARCHAR(120)     NULL,
  is_featured TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '1 = ana sayfa şeridinde göster',
  sort_order  SMALLINT     NOT NULL DEFAULT 0,
  is_active   TINYINT(1)   NOT NULL DEFAULT 1,
  INDEX idx_client_active (is_active, sort_order)
) ENGINE=InnoDB COMMENT='Referans firmalar';

INSERT INTO clients (name, logo_path, is_featured, sort_order) VALUES
('3C Metal','/uploads/clients/3cmetal.png',1,1),
('OTC','/uploads/clients/otc.png',1,2),
('Aroona','/uploads/clients/aroona.png',1,3),
('GOE','/uploads/clients/goe.png',1,4),
('NOE','/uploads/clients/noe.png',1,5),
('SLB','/uploads/clients/slb.png',1,6),
('Bureau Veritas','/uploads/clients/bureauveritas.png',1,7),
('ArcelorMittal','/uploads/clients/arcelormittal.png',1,8),
('Doka','/uploads/clients/doka.png',1,9),
('Türk Loydu','/uploads/clients/turk-loyd.png',1,10),
('İDO','/uploads/clients/ido.png',0,11),
('Karmod','/uploads/clients/karmod.png',0,12);

DROP TABLE IF EXISTS projects;
CREATE TABLE projects (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title        VARCHAR(200) NOT NULL,
  slug         VARCHAR(200) NOT NULL UNIQUE,
  client_id    INT UNSIGNED     NULL,
  service_id   INT UNSIGNED     NULL,
  summary      VARCHAR(600)     NULL,
  body         LONGTEXT         NULL,
  cover_image  VARCHAR(255)     NULL,
  gallery_json JSON             NULL,
  location     VARCHAR(160)     NULL,
  vessel_name  VARCHAR(160)     NULL,
  completed_at DATE             NULL,
  is_active    TINYINT(1)   NOT NULL DEFAULT 1,
  CONSTRAINT fk_project_client  FOREIGN KEY (client_id)  REFERENCES clients(id)  ON DELETE SET NULL,
  CONSTRAINT fk_project_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE SET NULL,
  INDEX idx_project_date (is_active, completed_at)
) ENGINE=InnoDB COMMENT='Tamamlanan projeler';

-- ═══════════════════════════════════════════════════════════════════════════════
-- F. BLOG
-- ═══════════════════════════════════════════════════════════════════════════════

DROP TABLE IF EXISTS categories;
CREATE TABLE categories (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name       VARCHAR(120) NOT NULL,
  slug       VARCHAR(120) NOT NULL UNIQUE,
  sort_order SMALLINT     NOT NULL DEFAULT 0
) ENGINE=InnoDB COMMENT='Blog kategorileri';

INSERT INTO categories (name, slug, sort_order) VALUES
('Company News','company-news',1),('Technical','technical',2),
('Projects','projects',3),('Safety','safety',4);

-- Blog listesi sorgusu:
--   SELECT p.*, c.name AS category, u.full_name AS author
--   FROM posts p
--   LEFT JOIN categories c ON c.id = p.category_id
--   LEFT JOIN users u      ON u.id = p.author_id
--   WHERE p.status='published' AND p.published_at <= NOW()
--   ORDER BY p.published_at DESC
--   LIMIT 9 OFFSET ?;
DROP TABLE IF EXISTS posts;
CREATE TABLE posts (
  id               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title            VARCHAR(220) NOT NULL,
  slug             VARCHAR(220) NOT NULL UNIQUE,
  category_id      INT UNSIGNED     NULL,
  author_id        INT UNSIGNED     NULL,
  excerpt          VARCHAR(500)     NULL COMMENT 'kart üzerindeki özet',
  body             LONGTEXT         NULL,
  cover_image      VARCHAR(255)     NULL COMMENT '16:10 oran önerilir',
  is_featured      TINYINT(1)   NOT NULL DEFAULT 0 COMMENT '1 = blog üstünde büyük kart',
  reading_minutes  TINYINT UNSIGNED NULL COMMENT 'okuma süresi — kayıtta hesapla: kelime/200',
  meta_title       VARCHAR(180)     NULL,
  meta_description VARCHAR(320)     NULL,
  status           ENUM('draft','published','archived') NOT NULL DEFAULT 'draft',
  published_at     DATETIME         NULL,
  view_count       INT UNSIGNED NOT NULL DEFAULT 0,
  created_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_post_cat FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
  INDEX idx_post_list (status, published_at),
  INDEX idx_post_featured (is_featured, published_at),
  FULLTEXT KEY ft_post (title, excerpt, body)
) ENGINE=InnoDB COMMENT='Blog yazıları';

DROP TABLE IF EXISTS tags;
CREATE TABLE tags (
  id   INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(80)  NOT NULL,
  slug VARCHAR(80)  NOT NULL UNIQUE
) ENGINE=InnoDB;

DROP TABLE IF EXISTS post_tags;
CREATE TABLE post_tags (
  post_id INT UNSIGNED NOT NULL,
  tag_id  INT UNSIGNED NOT NULL,
  PRIMARY KEY (post_id, tag_id),
  CONSTRAINT fk_pt_post FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
  CONSTRAINT fk_pt_tag  FOREIGN KEY (tag_id)  REFERENCES tags(id)  ON DELETE CASCADE
) ENGINE=InnoDB;

-- ═══════════════════════════════════════════════════════════════════════════════
-- G. FORMLAR
-- ═══════════════════════════════════════════════════════════════════════════════

-- contact.html → "Get a quote" formu buraya yazar.
DROP TABLE IF EXISTS quote_requests;
CREATE TABLE quote_requests (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  company       VARCHAR(160) NOT NULL,
  contact_name  VARCHAR(160) NOT NULL,
  email         VARCHAR(180) NOT NULL,
  phone         VARCHAR(40)      NULL,
  vessel_name   VARCHAR(160)     NULL,
  service_id    INT UNSIGNED     NULL,
  location      VARCHAR(160)     NULL COMMENT 'liman / mevki',
  message       TEXT         NOT NULL COMMENT 'iş kapsamı',
  attachment    VARCHAR(255)     NULL,
  status        ENUM('new','in_review','quoted','won','lost') NOT NULL DEFAULT 'new',
  admin_note    TEXT             NULL,
  ip_address    VARCHAR(45)      NULL,
  user_agent    VARCHAR(255)     NULL,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_quote_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE SET NULL,
  INDEX idx_quote_status (status, created_at)
) ENGINE=InnoDB COMMENT='Teklif talepleri';

DROP TABLE IF EXISTS job_openings;
CREATE TABLE job_openings (
  id           INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  title        VARCHAR(160) NOT NULL COMMENT 'Welder, Fitter, Diver ...',
  slug         VARCHAR(160) NOT NULL UNIQUE,
  department_id INT UNSIGNED    NULL,
  location     VARCHAR(160)     NULL,
  employment_type ENUM('full_time','contract','project','seasonal') NOT NULL DEFAULT 'full_time',
  description  LONGTEXT         NULL,
  requirements LONGTEXT         NULL,
  is_active    TINYINT(1)   NOT NULL DEFAULT 1,
  created_at   TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_job_dept FOREIGN KEY (department_id) REFERENCES departments(id) ON DELETE SET NULL,
  INDEX idx_job_active (is_active)
) ENGINE=InnoDB COMMENT='Açık pozisyonlar';

INSERT INTO job_openings (title, slug, employment_type) VALUES
('Welder','welder','full_time'),('Fitter','fitter','full_time'),
('Rigger','rigger','contract'),('Painter / Blaster','painter-blaster','contract'),
('Diver','diver','project'),('Supervisor','supervisor','full_time');

-- contact.html → "Careers" formu buraya yazar. CV dosyası /uploads/cv/ altına.
DROP TABLE IF EXISTS job_applications;
CREATE TABLE job_applications (
  id               INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  job_opening_id   INT UNSIGNED     NULL,
  full_name        VARCHAR(160) NOT NULL,
  email            VARCHAR(180) NOT NULL,
  phone            VARCHAR(40)      NULL,
  position         VARCHAR(160)     NULL COMMENT 'ilan seçilmediyse serbest metin',
  experience_years TINYINT UNSIGNED NULL,
  cv_path          VARCHAR(255)     NULL COMMENT '/uploads/cv/... — pdf|doc|docx, max 5 MB',
  note             TEXT             NULL,
  status           ENUM('new','reviewed','interview','hired','rejected') NOT NULL DEFAULT 'new',
  ip_address       VARCHAR(45)      NULL,
  created_at       TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_app_job FOREIGN KEY (job_opening_id) REFERENCES job_openings(id) ON DELETE SET NULL,
  INDEX idx_app_status (status, created_at)
) ENGINE=InnoDB COMMENT='İş başvuruları';

DROP TABLE IF EXISTS contact_messages;
CREATE TABLE contact_messages (
  id         INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name       VARCHAR(160) NOT NULL,
  email      VARCHAR(180) NOT NULL,
  phone      VARCHAR(40)      NULL,
  subject    VARCHAR(200)     NULL,
  message    TEXT         NOT NULL,
  is_read    TINYINT(1)   NOT NULL DEFAULT 0,
  ip_address VARCHAR(45)      NULL,
  created_at TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_msg_read (is_read, created_at)
) ENGINE=InnoDB COMMENT='İletişim formu mesajları';

DROP TABLE IF EXISTS newsletter_subscribers;
CREATE TABLE newsletter_subscribers (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  email         VARCHAR(180) NOT NULL UNIQUE,
  is_confirmed  TINYINT(1)   NOT NULL DEFAULT 0,
  confirm_token VARCHAR(64)      NULL,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  unsubscribed_at DATETIME       NULL
) ENGINE=InnoDB COMMENT='Bülten aboneleri';

-- ═══════════════════════════════════════════════════════════════════════════════
-- H. YÖNETİM
-- ═══════════════════════════════════════════════════════════════════════════════

DROP TABLE IF EXISTS users;
CREATE TABLE users (
  id            INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  full_name     VARCHAR(160) NOT NULL,
  email         VARCHAR(180) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL COMMENT 'password_hash() / bcrypt — ASLA düz metin',
  role          ENUM('admin','editor','viewer') NOT NULL DEFAULT 'editor',
  avatar        VARCHAR(255)     NULL,
  last_login_at DATETIME         NULL,
  is_active     TINYINT(1)   NOT NULL DEFAULT 1,
  created_at    TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB COMMENT='Panel kullanıcıları';

DROP TABLE IF EXISTS media;
CREATE TABLE media (
  id          INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  file_name   VARCHAR(255) NOT NULL,
  file_path   VARCHAR(255) NOT NULL COMMENT '/uploads/...',
  mime_type   VARCHAR(100)     NULL,
  file_size   INT UNSIGNED     NULL COMMENT 'byte',
  width       SMALLINT UNSIGNED NULL,
  height      SMALLINT UNSIGNED NULL,
  alt_text    VARCHAR(255)     NULL COMMENT 'erişilebilirlik + SEO',
  uploaded_by INT UNSIGNED     NULL,
  created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_media_user FOREIGN KEY (uploaded_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB COMMENT='Medya kütüphanesi';

DROP TABLE IF EXISTS activity_log;
CREATE TABLE activity_log (
  id          BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id     INT UNSIGNED     NULL,
  action      VARCHAR(80)  NOT NULL COMMENT 'create | update | delete | login',
  entity      VARCHAR(80)      NULL COMMENT 'tablo adı',
  entity_id   INT UNSIGNED     NULL,
  detail_json JSON             NULL,
  ip_address  VARCHAR(45)      NULL,
  created_at  TIMESTAMP    NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_log_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  INDEX idx_log (entity, entity_id, created_at)
) ENGINE=InnoDB COMMENT='İşlem günlüğü';

SET FOREIGN_KEY_CHECKS = 1;

-- ═══════════════════════════════════════════════════════════════════════════════
--  SIK KULLANILAN SORGULAR
-- ═══════════════════════════════════════════════════════════════════════════════
-- Header menüsü (dropdown dahil):
--   SELECT * FROM menu_items WHERE menu='header' AND is_active=1
--   ORDER BY COALESCE(parent_id,id), parent_id IS NOT NULL, sort_order;
--
-- Ana sayfa hizmet kartları:
--   SELECT slug,title,excerpt,icon_svg FROM services WHERE is_active=1 ORDER BY sort_order LIMIT 3;
--
-- Ana sayfa logo şeridi:
--   SELECT name,logo_path,website FROM clients WHERE is_active=1 AND is_featured=1 ORDER BY sort_order;
--
-- Hizmet detayı + maddeler (tek turda):
--   SELECT s.*, GROUP_CONCAT(i.label ORDER BY i.sort_order SEPARATOR '|') AS items
--   FROM services s LEFT JOIN service_items i ON i.service_id=s.id
--   WHERE s.slug=? GROUP BY s.id;
--
-- Blog: öne çıkan yazı (yoksa en yeni):
--   SELECT p.*, c.name AS category FROM posts p
--   LEFT JOIN categories c ON c.id=p.category_id
--   WHERE p.status='published' AND p.published_at <= NOW()
--   ORDER BY p.is_featured DESC, p.published_at DESC LIMIT 1;
--
-- Blog: kategori + arama + sayfalama (tek sorgu):
--   SELECT p.*, c.name AS category, c.slug AS category_slug
--   FROM posts p LEFT JOIN categories c ON c.id=p.category_id
--   WHERE p.status='published' AND p.published_at <= NOW()
--     AND (:category IS NULL OR c.slug = :category)
--     AND (:q IS NULL OR MATCH(p.title,p.excerpt,p.body) AGAINST (:q IN NATURAL LANGUAGE MODE))
--   ORDER BY p.published_at DESC
--   LIMIT 9 OFFSET :offset;
--
-- Blog: ilgili yazılar:
--   SELECT title,slug,cover_image,published_at FROM posts
--   WHERE category_id=:cat AND id<>:id AND status='published'
--   ORDER BY published_at DESC LIMIT 3;
--
-- Okunmamış talepler (panel bildirimi):
--   SELECT COUNT(*) FROM quote_requests WHERE status='new';
--   SELECT COUNT(*) FROM job_applications WHERE status='new';
--   SELECT COUNT(*) FROM contact_messages WHERE is_read=0;
