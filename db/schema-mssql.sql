/* ═══════════════════════════════════════════════════════════════════════════════
   SEAFORT — VERİTABANI ŞEMASI  ·  MICROSOFT SQL SERVER SÜRÜMÜ
   Hedef: SQL Server 2016 veya üzeri  (DROP TABLE IF EXISTS ve STRING_AGG için)
          STRING_AGG 2017+ ister; 2016'da FOR XML PATH kullanın.

   ÇALIŞTIRMA
     sqlcmd -S localhost -U sa -P '****' -i schema-mssql.sql
     veya SSMS'de açıp F5.

   MySQL sürümünden farklar (schema.sql ile karşılaştırma):
     INT UNSIGNED AUTO_INCREMENT  →  INT IDENTITY(1,1)
     ENUM(...)                    →  NVARCHAR + CHECK kısıtı
     TINYINT(1)                   →  BIT
     TIMESTAMP ON UPDATE          →  DATETIME2(0) + AFTER UPDATE trigger
     TEXT / LONGTEXT / JSON       →  NVARCHAR(MAX)  (JSON için ISJSON kontrolü)
     COMMENT '...'                →  satır yorumu (istenirse extended property)
     tablo içi INDEX              →  ayrı CREATE INDEX
     FULLTEXT KEY                 →  CREATE FULLTEXT INDEX (dosya sonunda, opsiyonel)
     LIMIT / OFFSET               →  OFFSET n ROWS FETCH NEXT m ROWS ONLY
     GROUP_CONCAT                 →  STRING_AGG

   ÖNEMLİ: Türkçe karakterler için tüm metin alanları NVARCHAR'dır ve
   sabitler N'...' önekiyle yazılmıştır. VARCHAR kullanırsanız ş/ğ/ı bozulur.
   ═══════════════════════════════════════════════════════════════════════════════ */

IF DB_ID(N'seafort') IS NULL
BEGIN
    CREATE DATABASE seafort;
END
GO

USE seafort;
GO

/* ── Tabloları bağımlılık sırasının TERSİNDEN düşür ──
   (MS SQL'de FOREIGN_KEY_CHECKS=0 karşılığı yoktur, sıra önemlidir) */
DROP TABLE IF EXISTS activity_log;
DROP TABLE IF EXISTS media;
DROP TABLE IF EXISTS newsletter_subscribers;
DROP TABLE IF EXISTS contact_messages;
DROP TABLE IF EXISTS job_applications;
DROP TABLE IF EXISTS job_openings;
DROP TABLE IF EXISTS quote_requests;
DROP TABLE IF EXISTS post_tags;
DROP TABLE IF EXISTS tags;
DROP TABLE IF EXISTS posts;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS projects;
DROP TABLE IF EXISTS clients;
DROP TABLE IF EXISTS team_members;
DROP TABLE IF EXISTS departments;
DROP TABLE IF EXISTS stats;
DROP TABLE IF EXISTS core_values;
DROP TABLE IF EXISTS service_steps;
DROP TABLE IF EXISTS service_items;
DROP TABLE IF EXISTS services;
DROP TABLE IF EXISTS page_sections;
DROP TABLE IF EXISTS pages;
DROP TABLE IF EXISTS menu_items;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS settings;
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   A. SİTE AYARLARI VE MENÜ
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TABLE settings (
    id            INT IDENTITY(1,1) NOT NULL,
    setting_key   NVARCHAR(64)   NOT NULL,          -- ör. site_email
    setting_value NVARCHAR(MAX)      NULL,          -- değer (HTML olabilir)
    setting_group NVARCHAR(32)   NOT NULL CONSTRAINT DF_settings_group DEFAULT N'general',
    is_public     BIT            NOT NULL CONSTRAINT DF_settings_public DEFAULT 1,
    updated_at    DATETIME2(0)   NOT NULL CONSTRAINT DF_settings_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_settings PRIMARY KEY (id),
    CONSTRAINT UQ_settings_key UNIQUE (setting_key),
    CONSTRAINT CK_settings_group CHECK
        (setting_group IN (N'general', N'contact', N'social', N'seo', N'cta'))
);
CREATE INDEX IX_settings_group ON settings (setting_group);
GO

INSERT INTO settings (setting_key, setting_value, setting_group) VALUES
(N'site_title',       N'Seafort',                                                 N'general'),
(N'site_tagline',     N'Offshore-Repair and Maintenance Ship Services 24h/7days', N'general'),
(N'logo_header',      N'/assets/img/logo-white.png',                              N'general'),
(N'logo_footer',      N'/assets/img/logo-black.png',                              N'general'),
(N'favicon',          N'/assets/img/favicon.png',                                 N'general'),
(N'site_email',       N'info@seafortservice.com',                                 N'contact'),
(N'site_phone',       N'+90 000 000 00 00',                                       N'contact'),
(N'emergency_phone',  N'+90 000 000 00 00',                                       N'contact'),
(N'address',          N'Marmaris, Muğla, Türkiye',                                N'contact'),
(N'working_hours',    N'24 h / 7 days',                                           N'contact'),
(N'map_embed',        N'<iframe src="https://www.google.com/maps/embed?..."></iframe>', N'contact'),
(N'social_linkedin',  N'https://linkedin.com/company/seafort-service',            N'social'),
(N'social_youtube',   N'https://www.youtube.com/@SeafortService',                 N'social'),
(N'social_instagram', N'https://www.instagram.com/seafortservice',                N'social'),
(N'social_facebook',  N'https://www.facebook.com/',                               N'social'),
(N'cta_title',        N'Unrivaled Service Excellence',                            N'cta'),
(N'cta_text',         N'Reliable Service, Anytime. We know how important rig operations are...', N'cta'),
(N'cta_button_label', N'Get in touch',                                            N'cta'),
(N'cta_button_url',   N'/contact',                                                N'cta'),
(N'copyright_text',   N'© Seafort. All Rights Reserved 2026',                     N'general'),
(N'google_analytics', N'',                                                        N'seo'),
(N'default_og_image', N'/assets/img/og-default.jpg',                              N'seo');
GO

/* DİKKAT: parent_id kendine referans verir. MS SQL, kendine referans veren
   FK'lerde ON DELETE CASCADE'e izin VERMEZ ("cycles or multiple cascade paths").
   Bu yüzden NO ACTION bırakıldı — alt kayıtları uygulama tarafında veya
   aşağıdaki INSTEAD OF trigger ile silin.                                      */
CREATE TABLE menu_items (
    id          INT IDENTITY(1,1) NOT NULL,
    menu        NVARCHAR(10)  NOT NULL CONSTRAINT DF_menu_menu DEFAULT N'header',
    parent_id   INT               NULL,   -- NULL = üst seviye, dolu = dropdown öğesi
    label       NVARCHAR(80)  NOT NULL,
    description NVARCHAR(160)     NULL,   -- dropdown içindeki açıklama satırı
    icon_svg    NVARCHAR(MAX)     NULL,   -- ham <svg> kodu
    url         NVARCHAR(255) NOT NULL,
    target      NVARCHAR(10)  NOT NULL CONSTRAINT DF_menu_target DEFAULT N'_self',
    sort_order  SMALLINT      NOT NULL CONSTRAINT DF_menu_sort DEFAULT 0,
    is_active   BIT           NOT NULL CONSTRAINT DF_menu_active DEFAULT 1,
    CONSTRAINT PK_menu_items PRIMARY KEY (id),
    CONSTRAINT FK_menu_parent FOREIGN KEY (parent_id) REFERENCES menu_items(id),
    CONSTRAINT CK_menu_menu   CHECK (menu   IN (N'header', N'footer', N'mobile')),
    CONSTRAINT CK_menu_target CHECK (target IN (N'_self', N'_blank'))
);
CREATE INDEX IX_menu_list ON menu_items (menu, is_active, sort_order);
GO

/* Açık id yazacağımız için IDENTITY_INSERT açılır (MySQL'de gerekmiyordu) */
SET IDENTITY_INSERT menu_items ON;
INSERT INTO menu_items (id, menu, parent_id, label, description, url, sort_order) VALUES
( 1, N'header', NULL, N'Home',               NULL,                             N'/',                   1),
( 2, N'header', NULL, N'About Us',           NULL,                             N'/values',             2),
( 3, N'header', NULL, N'Services',           NULL,                             N'/maintenance-repair', 3),
( 4, N'header', NULL, N'Blog',               NULL,                             N'/blog',               4),
( 5, N'header', NULL, N'Careers',            NULL,                             N'/contact',            5),
( 6, N'header',    2, N'Values',             N'Kurumsal değerlerimiz',          N'/values',             1),
( 7, N'header',    2, N'Manpower & Team',    N'400+ nitelikli çalışan',         N'/manpower-team',      2),
( 8, N'header',    2, N'Marmaris',           N'Üs limanımız ve tesisler',       N'/marmaris',           3),
( 9, N'header',    2, N'References',         N'Birlikte çalıştığımız markalar', N'/references',         4),
(10, N'header',    3, N'Maintenance Repair', N'Bakım, onarım ve yenileme',      N'/maintenance-repair', 1),
(11, N'header',    3, N'Ship Construction',  N'İmalat ve devreye alma',         N'/ship-construction',  2),
(12, N'header',    3, N'Ship Supply',        N'Kumanya, yedek parça, ekipman',  N'/ship-supply',        3),
(20, N'footer', NULL, N'Maintenance Repair', NULL,                             N'/maintenance-repair', 1),
(21, N'footer', NULL, N'Ship Construction',  NULL,                             N'/ship-construction',  2),
(22, N'footer', NULL, N'Ship Supply',        NULL,                             N'/ship-supply',        3);
SET IDENTITY_INSERT menu_items OFF;
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   B. SAYFALAR
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TABLE pages (
    id                INT IDENTITY(1,1) NOT NULL,
    slug              NVARCHAR(100) NOT NULL,   -- home, values, marmaris ...
    title             NVARCHAR(160) NOT NULL,
    hero_title        NVARCHAR(255)     NULL,   -- büyük H1, <br> kullanılabilir
    hero_subtitle     NVARCHAR(MAX)     NULL,
    hero_image        NVARCHAR(255)     NULL,   -- /uploads/hero/...
    hero_button_label NVARCHAR(60)      NULL,
    hero_button_url   NVARCHAR(255)     NULL,
    body              NVARCHAR(MAX)     NULL,   -- editör HTML'i
    meta_title        NVARCHAR(180)     NULL,
    meta_description  NVARCHAR(320)     NULL,
    og_image          NVARCHAR(255)     NULL,
    status            NVARCHAR(12)  NOT NULL CONSTRAINT DF_pages_status DEFAULT N'published',
    sort_order        SMALLINT      NOT NULL CONSTRAINT DF_pages_sort DEFAULT 0,
    created_at        DATETIME2(0)  NOT NULL CONSTRAINT DF_pages_crt DEFAULT SYSUTCDATETIME(),
    updated_at        DATETIME2(0)  NOT NULL CONSTRAINT DF_pages_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_pages PRIMARY KEY (id),
    CONSTRAINT UQ_pages_slug UNIQUE (slug),
    CONSTRAINT CK_pages_status CHECK (status IN (N'draft', N'published'))
);
CREATE INDEX IX_pages_status ON pages (status);
GO

INSERT INTO pages (slug, title, hero_title, hero_subtitle, hero_image,
                   hero_button_label, hero_button_url, meta_title, meta_description) VALUES
(N'home', N'Home',
 N'Welcome to Seafort<br>Offshore Repair and Maintenance Services',
 N'At Seafort, we are proud to offer the rig market a comprehensive range of repair and upgrade solutions. Our dedication to excellence guarantees that we meet the diverse needs of our clients with unparalleled precision and quality.',
 N'/uploads/hero/home.jpg', N'Get in touch', N'/contact',
 N'Home - Seafort', N'Offshore repair and maintenance services for the rig market.'),
(N'values', N'Values', N'Values',
 N'The principles that decide how we work, quote and deliver.',
 NULL, NULL, NULL, N'Values - Seafort', N'Seafort operating principles.'),
(N'manpower-team', N'Manpower & Team', N'Manpower & Team',
 N'400+ skilled employees, mobilised where and when the job needs them.',
 NULL, NULL, NULL, N'Manpower & Team - Seafort', N'Seafort workforce and departments.'),
(N'marmaris', N'Marmaris', N'Marmaris',
 N'Our home port on the Turkish south-west coast — all-weather, 24/7.',
 NULL, NULL, NULL, N'Marmaris - Seafort', N'Seafort base of operations.'),
(N'references', N'References', N'References', N'Who we collaborate with.',
 NULL, NULL, NULL, N'References - Seafort', N'Brands Seafort works with.'),
(N'blog', N'Blog', N'Blog', N'News, technical notes and project updates from the yard.',
 NULL, NULL, NULL, N'Blog - Seafort', N'Seafort news and technical notes.'),
(N'contact', N'Careers & Contact', N'Careers & Contact',
 N'Request a quote, or send us your CV.',
 NULL, NULL, NULL, N'Careers & Contact - Seafort', N'Request a quote or apply to Seafort.');
GO

CREATE TABLE page_sections (
    id           INT IDENTITY(1,1) NOT NULL,
    page_id      INT           NOT NULL,
    section_type NVARCHAR(20)  NOT NULL CONSTRAINT DF_ps_type DEFAULT N'text',
    eyebrow      NVARCHAR(80)      NULL,   -- küçük mavi üst başlık
    title        NVARCHAR(200)     NULL,
    content      NVARCHAR(MAX)     NULL,
    image        NVARCHAR(255)     NULL,
    extra_json   NVARCHAR(MAX)     NULL,   -- bloğa özel ek alanlar (JSON)
    sort_order   SMALLINT      NOT NULL CONSTRAINT DF_ps_sort DEFAULT 0,
    is_active    BIT           NOT NULL CONSTRAINT DF_ps_active DEFAULT 1,
    CONSTRAINT PK_page_sections PRIMARY KEY (id),
    CONSTRAINT FK_ps_page FOREIGN KEY (page_id) REFERENCES pages(id) ON DELETE CASCADE,
    CONSTRAINT CK_ps_type CHECK (section_type IN
        (N'text', N'image_text', N'cards', N'stats', N'logos', N'cta', N'gallery', N'form')),
    CONSTRAINT CK_ps_json CHECK (extra_json IS NULL OR ISJSON(extra_json) = 1)
);
CREATE INDEX IX_ps_page ON page_sections (page_id, sort_order);
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   C. HİZMETLER
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TABLE services (
    id               INT IDENTITY(1,1) NOT NULL,
    slug             NVARCHAR(100) NOT NULL,
    title            NVARCHAR(160) NOT NULL,
    excerpt          NVARCHAR(400)     NULL,   -- karttaki kısa metin
    body             NVARCHAR(MAX)     NULL,
    icon_svg         NVARCHAR(MAX)     NULL,
    hero_image       NVARCHAR(255)     NULL,
    gallery_json     NVARCHAR(MAX)     NULL,   -- ["/uploads/x.jpg", ...]
    meta_title       NVARCHAR(180)     NULL,
    meta_description NVARCHAR(320)     NULL,
    sort_order       SMALLINT      NOT NULL CONSTRAINT DF_svc_sort DEFAULT 0,
    is_active        BIT           NOT NULL CONSTRAINT DF_svc_active DEFAULT 1,
    created_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_svc_crt DEFAULT SYSUTCDATETIME(),
    updated_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_svc_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_services PRIMARY KEY (id),
    CONSTRAINT UQ_services_slug UNIQUE (slug),
    CONSTRAINT CK_svc_json CHECK (gallery_json IS NULL OR ISJSON(gallery_json) = 1)
);
CREATE INDEX IX_svc_active ON services (is_active, sort_order);
GO

SET IDENTITY_INSERT services ON;
INSERT INTO services (id, slug, title, excerpt, sort_order) VALUES
(1, N'maintenance-repair', N'Maintenance Repair',
 N'Seafort delivers specialized maintenance and repair solutions to ensure your marine assets remain in peak condition.', 1),
(2, N'ship-construction', N'Ship Construction',
 N'Seafort provides all-encompassing marine solutions to support seamless and efficient maritime operations.', 2),
(3, N'ship-supply', N'Ship Supply',
 N'Seafort swiftly provides essential ship supplies to optimize your vessel''s performance.', 3);
SET IDENTITY_INSERT services OFF;
GO

CREATE TABLE service_items (
    id         INT IDENTITY(1,1) NOT NULL,
    service_id INT           NOT NULL,
    label      NVARCHAR(200) NOT NULL,
    sort_order SMALLINT      NOT NULL CONSTRAINT DF_si_sort DEFAULT 0,
    CONSTRAINT PK_service_items PRIMARY KEY (id),
    CONSTRAINT FK_si_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE CASCADE
);
CREATE INDEX IX_si_service ON service_items (service_id, sort_order);
GO

INSERT INTO service_items (service_id, label, sort_order) VALUES
(1, N'Steel renewal and structural repair', 1),
(1, N'Pipe fabrication, replacement and pressure testing', 2),
(1, N'Blasting, painting and coating', 3),
(1, N'Mechanical and hydraulic overhaul', 4),
(1, N'Underwater inspection and repair', 5),
(1, N'Emergency call-out, 24/7', 6),
(2, N'Hull and block fabrication', 1),
(2, N'Outfitting and system installation', 2),
(2, N'Welding to class-approved procedures', 3),
(3, N'Safety and PPE equipment', 1),
(3, N'Deck, engine and cabin stores', 2),
(3, N'Spare parts sourcing and expediting', 3);
GO

CREATE TABLE service_steps (
    id          INT IDENTITY(1,1) NOT NULL,
    service_id  INT               NULL,   -- NULL = tüm hizmetler için ortak
    step_no     TINYINT       NOT NULL,
    title       NVARCHAR(160) NOT NULL,
    description NVARCHAR(400)     NULL,
    icon_svg    NVARCHAR(MAX)     NULL,
    CONSTRAINT PK_service_steps PRIMARY KEY (id),
    CONSTRAINT FK_ss_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE CASCADE
);
CREATE INDEX IX_ss_service ON service_steps (service_id, step_no);
GO

INSERT INTO service_steps (service_id, step_no, title, description) VALUES
(NULL, 1, N'Survey & quote',       N'We inspect, agree the scope in writing and give you a fixed schedule.'),
(NULL, 2, N'Mobilise',             N'Crew, equipment and certificates on site — usually within 24-48 hours.'),
(NULL, 3, N'Deliver & hand over',  N'Daily reporting, class inspection and a complete handover file.');
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   D. KURUMSAL
   ═══════════════════════════════════════════════════════════════════════════════ */

/* NOT: "values" hem MySQL hem T-SQL'de ayrılmış kelimedir → core_values */
CREATE TABLE core_values (
    id          INT IDENTITY(1,1) NOT NULL,
    title       NVARCHAR(160) NOT NULL,
    description NVARCHAR(600)     NULL,
    icon_svg    NVARCHAR(MAX)     NULL,
    sort_order  SMALLINT      NOT NULL CONSTRAINT DF_cv_sort DEFAULT 0,
    is_active   BIT           NOT NULL CONSTRAINT DF_cv_active DEFAULT 1,
    CONSTRAINT PK_core_values PRIMARY KEY (id)
);
GO

INSERT INTO core_values (title, description, sort_order) VALUES
(N'Safety first',             N'Every job starts with a risk assessment and ends with a debrief.', 1),
(N'Quality without excuses',  N'Certified welders, documented procedures, third-party inspection.', 2),
(N'People we keep',           N'Long-term crews, trained in-house.', 3);
GO

CREATE TABLE stats (
    id         INT IDENTITY(1,1) NOT NULL,
    label      NVARCHAR(120) NOT NULL,   -- Customer Satisfaction
    value      INT           NOT NULL,   -- sayaç hedefi (data-to)
    prefix     NVARCHAR(8)       NULL,
    suffix     NVARCHAR(8)       NULL,   -- % veya +
    sort_order SMALLINT      NOT NULL CONSTRAINT DF_stats_sort DEFAULT 0,
    is_active  BIT           NOT NULL CONSTRAINT DF_stats_active DEFAULT 1,
    CONSTRAINT PK_stats PRIMARY KEY (id)
);
GO

INSERT INTO stats (label, value, suffix, sort_order) VALUES
(N'Customer Satisfaction',      100, N'%', 1),
(N'Customers Worldwide',         20, N'+', 2),
(N'Skilled Employees',          400, N'+', 3),
(N'Years of Marine Experience',  25, N'+', 4);
GO

CREATE TABLE departments (
    id         INT IDENTITY(1,1) NOT NULL,
    name       NVARCHAR(120) NOT NULL,
    slug       NVARCHAR(120) NOT NULL,
    sort_order SMALLINT      NOT NULL CONSTRAINT DF_dept_sort DEFAULT 0,
    CONSTRAINT PK_departments PRIMARY KEY (id),
    CONSTRAINT UQ_dept_slug UNIQUE (slug)
);
GO

INSERT INTO departments (name, slug, sort_order) VALUES
(N'Management', N'management', 1), (N'Operations', N'operations', 2),
(N'Welding & Fabrication', N'welding', 3), (N'Diving', N'diving', 4),
(N'QHSE', N'qhse', 5), (N'Procurement', N'procurement', 6);
GO

CREATE TABLE team_members (
    id            INT IDENTITY(1,1) NOT NULL,
    full_name     NVARCHAR(160) NOT NULL,
    position      NVARCHAR(160)     NULL,
    department_id INT               NULL,
    photo         NVARCHAR(255)     NULL,   -- /uploads/team/... 4:5 oran
    bio           NVARCHAR(MAX)     NULL,
    email         NVARCHAR(160)     NULL,
    linkedin      NVARCHAR(255)     NULL,
    sort_order    SMALLINT      NOT NULL CONSTRAINT DF_tm_sort DEFAULT 0,
    is_active     BIT           NOT NULL CONSTRAINT DF_tm_active DEFAULT 1,
    CONSTRAINT PK_team_members PRIMARY KEY (id),
    CONSTRAINT FK_tm_dept FOREIGN KEY (department_id)
        REFERENCES departments(id) ON DELETE SET NULL
);
CREATE INDEX IX_tm_active ON team_members (is_active, sort_order);
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   E. REFERANSLAR VE PROJELER
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TABLE clients (
    id          INT IDENTITY(1,1) NOT NULL,
    name        NVARCHAR(160) NOT NULL,
    logo_path   NVARCHAR(255) NOT NULL,   -- şeffaf PNG, yükseklik ~120px
    website     NVARCHAR(255)     NULL,
    sector      NVARCHAR(120)     NULL,
    is_featured BIT           NOT NULL CONSTRAINT DF_cl_feat DEFAULT 0,  -- 1 = ana sayfa şeridi
    sort_order  SMALLINT      NOT NULL CONSTRAINT DF_cl_sort DEFAULT 0,
    is_active   BIT           NOT NULL CONSTRAINT DF_cl_active DEFAULT 1,
    CONSTRAINT PK_clients PRIMARY KEY (id)
);
CREATE INDEX IX_cl_active ON clients (is_active, sort_order);
GO

INSERT INTO clients (name, logo_path, is_featured, sort_order) VALUES
(N'3C Metal',       N'/uploads/clients/3cmetal.png',       1,  1),
(N'OTC',            N'/uploads/clients/otc.png',           1,  2),
(N'Aroona',         N'/uploads/clients/aroona.png',        1,  3),
(N'GOE',            N'/uploads/clients/goe.png',           1,  4),
(N'NOE',            N'/uploads/clients/noe.png',           1,  5),
(N'SLB',            N'/uploads/clients/slb.png',           1,  6),
(N'Bureau Veritas', N'/uploads/clients/bureauveritas.png', 1,  7),
(N'ArcelorMittal',  N'/uploads/clients/arcelormittal.png', 1,  8),
(N'Doka',           N'/uploads/clients/doka.png',          1,  9),
(N'Türk Loydu',     N'/uploads/clients/turk-loyd.png',     1, 10),
(N'İDO',            N'/uploads/clients/ido.png',           0, 11),
(N'Karmod',         N'/uploads/clients/karmod.png',        0, 12);
GO

CREATE TABLE projects (
    id           INT IDENTITY(1,1) NOT NULL,
    title        NVARCHAR(200) NOT NULL,
    slug         NVARCHAR(200) NOT NULL,
    client_id    INT               NULL,
    service_id   INT               NULL,
    summary      NVARCHAR(600)     NULL,
    body         NVARCHAR(MAX)     NULL,
    cover_image  NVARCHAR(255)     NULL,
    gallery_json NVARCHAR(MAX)     NULL,
    location     NVARCHAR(160)     NULL,
    vessel_name  NVARCHAR(160)     NULL,
    completed_at DATE              NULL,
    is_active    BIT           NOT NULL CONSTRAINT DF_pr_active DEFAULT 1,
    CONSTRAINT PK_projects PRIMARY KEY (id),
    CONSTRAINT UQ_pr_slug UNIQUE (slug),
    CONSTRAINT FK_pr_client  FOREIGN KEY (client_id)  REFERENCES clients(id)  ON DELETE SET NULL,
    CONSTRAINT FK_pr_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE SET NULL,
    CONSTRAINT CK_pr_json CHECK (gallery_json IS NULL OR ISJSON(gallery_json) = 1)
);
CREATE INDEX IX_pr_date ON projects (is_active, completed_at);
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   F. BLOG
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TABLE categories (
    id         INT IDENTITY(1,1) NOT NULL,
    name       NVARCHAR(120) NOT NULL,
    slug       NVARCHAR(120) NOT NULL,
    sort_order SMALLINT      NOT NULL CONSTRAINT DF_cat_sort DEFAULT 0,
    CONSTRAINT PK_categories PRIMARY KEY (id),
    CONSTRAINT UQ_cat_slug UNIQUE (slug)
);
GO

INSERT INTO categories (name, slug, sort_order) VALUES
(N'Company News', N'company-news', 1), (N'Technical', N'technical', 2),
(N'Projects', N'projects', 3), (N'Safety', N'safety', 4);
GO

CREATE TABLE users (
    id            INT IDENTITY(1,1) NOT NULL,
    full_name     NVARCHAR(160) NOT NULL,
    email         NVARCHAR(180) NOT NULL,
    password_hash NVARCHAR(255) NOT NULL,   -- bcrypt/argon2 — ASLA düz metin
    role          NVARCHAR(10)  NOT NULL CONSTRAINT DF_usr_role DEFAULT N'editor',
    avatar        NVARCHAR(255)     NULL,
    bio           NVARCHAR(MAX)     NULL,
    last_login_at DATETIME2(0)      NULL,
    is_active     BIT           NOT NULL CONSTRAINT DF_usr_active DEFAULT 1,
    created_at    DATETIME2(0)  NOT NULL CONSTRAINT DF_usr_crt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_users PRIMARY KEY (id),
    CONSTRAINT UQ_usr_email UNIQUE (email),
    CONSTRAINT CK_usr_role CHECK (role IN (N'admin', N'editor', N'viewer'))
);
GO

CREATE TABLE posts (
    id               INT IDENTITY(1,1) NOT NULL,
    title            NVARCHAR(220) NOT NULL,
    slug             NVARCHAR(220) NOT NULL,
    category_id      INT               NULL,
    author_id        INT               NULL,
    excerpt          NVARCHAR(500)     NULL,   -- kart özeti
    body             NVARCHAR(MAX)     NULL,
    cover_image      NVARCHAR(255)     NULL,   -- 16:10 oran
    is_featured      BIT           NOT NULL CONSTRAINT DF_post_feat DEFAULT 0,
    reading_minutes  TINYINT           NULL,   -- kelime/200 olarak kayıtta hesapla
    meta_title       NVARCHAR(180)     NULL,
    meta_description NVARCHAR(320)     NULL,
    status           NVARCHAR(12)  NOT NULL CONSTRAINT DF_post_status DEFAULT N'draft',
    published_at     DATETIME2(0)      NULL,
    view_count       INT           NOT NULL CONSTRAINT DF_post_views DEFAULT 0,
    created_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_post_crt DEFAULT SYSUTCDATETIME(),
    updated_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_post_upd DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_posts PRIMARY KEY (id),
    CONSTRAINT UQ_post_slug UNIQUE (slug),
    CONSTRAINT FK_post_cat    FOREIGN KEY (category_id) REFERENCES categories(id) ON DELETE SET NULL,
    CONSTRAINT FK_post_author FOREIGN KEY (author_id)   REFERENCES users(id)      ON DELETE SET NULL,
    CONSTRAINT CK_post_status CHECK (status IN (N'draft', N'published', N'archived'))
);
CREATE INDEX IX_post_list ON posts (status, published_at);
CREATE INDEX IX_post_feat ON posts (is_featured, published_at);
GO

CREATE TABLE tags (
    id   INT IDENTITY(1,1) NOT NULL,
    name NVARCHAR(80) NOT NULL,
    slug NVARCHAR(80) NOT NULL,
    CONSTRAINT PK_tags PRIMARY KEY (id),
    CONSTRAINT UQ_tag_slug UNIQUE (slug)
);
GO

CREATE TABLE post_tags (
    post_id INT NOT NULL,
    tag_id  INT NOT NULL,
    CONSTRAINT PK_post_tags PRIMARY KEY (post_id, tag_id),
    CONSTRAINT FK_pt_post FOREIGN KEY (post_id) REFERENCES posts(id) ON DELETE CASCADE,
    CONSTRAINT FK_pt_tag  FOREIGN KEY (tag_id)  REFERENCES tags(id)  ON DELETE CASCADE
);
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   G. FORMLAR
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TABLE quote_requests (
    id           INT IDENTITY(1,1) NOT NULL,
    company      NVARCHAR(160) NOT NULL,
    contact_name NVARCHAR(160) NOT NULL,
    email        NVARCHAR(180) NOT NULL,
    phone        NVARCHAR(40)      NULL,
    vessel_name  NVARCHAR(160)     NULL,
    service_id   INT               NULL,
    location     NVARCHAR(160)     NULL,   -- liman / mevki
    message      NVARCHAR(MAX) NOT NULL,   -- iş kapsamı
    attachment   NVARCHAR(255)     NULL,
    status       NVARCHAR(12)  NOT NULL CONSTRAINT DF_qr_status DEFAULT N'new',
    admin_note   NVARCHAR(MAX)     NULL,
    ip_address   NVARCHAR(45)      NULL,
    user_agent   NVARCHAR(255)     NULL,
    created_at   DATETIME2(0)  NOT NULL CONSTRAINT DF_qr_crt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_quote_requests PRIMARY KEY (id),
    CONSTRAINT FK_qr_service FOREIGN KEY (service_id) REFERENCES services(id) ON DELETE SET NULL,
    CONSTRAINT CK_qr_status CHECK (status IN
        (N'new', N'in_review', N'quoted', N'won', N'lost'))
);
CREATE INDEX IX_qr_status ON quote_requests (status, created_at);
GO

CREATE TABLE job_openings (
    id              INT IDENTITY(1,1) NOT NULL,
    title           NVARCHAR(160) NOT NULL,   -- Welder, Fitter, Diver ...
    slug            NVARCHAR(160) NOT NULL,
    department_id   INT               NULL,
    location        NVARCHAR(160)     NULL,
    employment_type NVARCHAR(12)  NOT NULL CONSTRAINT DF_jo_type DEFAULT N'full_time',
    description     NVARCHAR(MAX)     NULL,
    requirements    NVARCHAR(MAX)     NULL,
    is_active       BIT           NOT NULL CONSTRAINT DF_jo_active DEFAULT 1,
    created_at      DATETIME2(0)  NOT NULL CONSTRAINT DF_jo_crt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_job_openings PRIMARY KEY (id),
    CONSTRAINT UQ_jo_slug UNIQUE (slug),
    CONSTRAINT FK_jo_dept FOREIGN KEY (department_id)
        REFERENCES departments(id) ON DELETE SET NULL,
    CONSTRAINT CK_jo_type CHECK (employment_type IN
        (N'full_time', N'contract', N'project', N'seasonal'))
);
CREATE INDEX IX_jo_active ON job_openings (is_active);
GO

INSERT INTO job_openings (title, slug, employment_type) VALUES
(N'Welder', N'welder', N'full_time'), (N'Fitter', N'fitter', N'full_time'),
(N'Rigger', N'rigger', N'contract'),  (N'Painter / Blaster', N'painter-blaster', N'contract'),
(N'Diver', N'diver', N'project'),     (N'Supervisor', N'supervisor', N'full_time');
GO

CREATE TABLE job_applications (
    id               INT IDENTITY(1,1) NOT NULL,
    job_opening_id   INT               NULL,
    full_name        NVARCHAR(160) NOT NULL,
    email            NVARCHAR(180) NOT NULL,
    phone            NVARCHAR(40)      NULL,
    position         NVARCHAR(160)     NULL,
    experience_years TINYINT           NULL,
    cv_path          NVARCHAR(255)     NULL,   -- /uploads/cv/... pdf|doc|docx, max 5 MB
    note             NVARCHAR(MAX)     NULL,
    status           NVARCHAR(12)  NOT NULL CONSTRAINT DF_ja_status DEFAULT N'new',
    ip_address       NVARCHAR(45)      NULL,
    created_at       DATETIME2(0)  NOT NULL CONSTRAINT DF_ja_crt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_job_applications PRIMARY KEY (id),
    CONSTRAINT FK_ja_job FOREIGN KEY (job_opening_id)
        REFERENCES job_openings(id) ON DELETE SET NULL,
    CONSTRAINT CK_ja_status CHECK (status IN
        (N'new', N'reviewed', N'interview', N'hired', N'rejected'))
);
CREATE INDEX IX_ja_status ON job_applications (status, created_at);
GO

CREATE TABLE contact_messages (
    id         INT IDENTITY(1,1) NOT NULL,
    name       NVARCHAR(160) NOT NULL,
    email      NVARCHAR(180) NOT NULL,
    phone      NVARCHAR(40)      NULL,
    subject    NVARCHAR(200)     NULL,
    message    NVARCHAR(MAX) NOT NULL,
    is_read    BIT           NOT NULL CONSTRAINT DF_cm_read DEFAULT 0,
    ip_address NVARCHAR(45)      NULL,
    created_at DATETIME2(0)  NOT NULL CONSTRAINT DF_cm_crt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_contact_messages PRIMARY KEY (id)
);
CREATE INDEX IX_cm_read ON contact_messages (is_read, created_at);
GO

CREATE TABLE newsletter_subscribers (
    id              INT IDENTITY(1,1) NOT NULL,
    email           NVARCHAR(180) NOT NULL,
    is_confirmed    BIT           NOT NULL CONSTRAINT DF_ns_conf DEFAULT 0,
    confirm_token   NVARCHAR(64)      NULL,
    created_at      DATETIME2(0)  NOT NULL CONSTRAINT DF_ns_crt DEFAULT SYSUTCDATETIME(),
    unsubscribed_at DATETIME2(0)      NULL,
    CONSTRAINT PK_newsletter PRIMARY KEY (id),
    CONSTRAINT UQ_ns_email UNIQUE (email)
);
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   H. YÖNETİM
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TABLE media (
    id          INT IDENTITY(1,1) NOT NULL,
    file_name   NVARCHAR(255) NOT NULL,
    file_path   NVARCHAR(255) NOT NULL,   -- /uploads/...
    mime_type   NVARCHAR(100)     NULL,
    file_size   INT               NULL,   -- byte
    width       SMALLINT          NULL,
    height      SMALLINT          NULL,
    alt_text    NVARCHAR(255)     NULL,   -- erişilebilirlik + SEO
    uploaded_by INT               NULL,
    created_at  DATETIME2(0)  NOT NULL CONSTRAINT DF_md_crt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_media PRIMARY KEY (id),
    CONSTRAINT FK_md_user FOREIGN KEY (uploaded_by) REFERENCES users(id) ON DELETE SET NULL
);
GO

CREATE TABLE activity_log (
    id          BIGINT IDENTITY(1,1) NOT NULL,
    user_id     INT               NULL,
    action      NVARCHAR(80)  NOT NULL,   -- create | update | delete | login
    entity      NVARCHAR(80)      NULL,   -- tablo adı
    entity_id   INT               NULL,
    detail_json NVARCHAR(MAX)     NULL,
    ip_address  NVARCHAR(45)      NULL,
    created_at  DATETIME2(0)  NOT NULL CONSTRAINT DF_al_crt DEFAULT SYSUTCDATETIME(),
    CONSTRAINT PK_activity_log PRIMARY KEY (id),
    CONSTRAINT FK_al_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
    CONSTRAINT CK_al_json CHECK (detail_json IS NULL OR ISJSON(detail_json) = 1)
);
CREATE INDEX IX_al_entity ON activity_log (entity, entity_id, created_at);
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   updated_at TRIGGER'LARI
   MySQL'deki "ON UPDATE CURRENT_TIMESTAMP" karşılığı yok, trigger şart.
   ═══════════════════════════════════════════════════════════════════════════════ */

CREATE TRIGGER trg_settings_updated ON settings AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t SET updated_at = SYSUTCDATETIME()
    FROM settings t INNER JOIN inserted i ON i.id = t.id;
END
GO

CREATE TRIGGER trg_pages_updated ON pages AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t SET updated_at = SYSUTCDATETIME()
    FROM pages t INNER JOIN inserted i ON i.id = t.id;
END
GO

CREATE TRIGGER trg_services_updated ON services AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t SET updated_at = SYSUTCDATETIME()
    FROM services t INNER JOIN inserted i ON i.id = t.id;
END
GO

CREATE TRIGGER trg_posts_updated ON posts AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    UPDATE t SET updated_at = SYSUTCDATETIME()
    FROM posts t INNER JOIN inserted i ON i.id = t.id;
END
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   TAM METİN ARAMA (OPSİYONEL)
   Yalnızca "Full-Text Search" bileşeni kuruluysa çalışır. Kontrol:
       SELECT SERVERPROPERTY('IsFullTextInstalled');   -- 1 dönmeli
   Kurulu değilse bu bloğu atlayın ve aramada LIKE kullanın (aşağıda örnek var).
   ═══════════════════════════════════════════════════════════════════════════════ */
IF SERVERPROPERTY('IsFullTextInstalled') = 1
BEGIN
    IF NOT EXISTS (SELECT 1 FROM sys.fulltext_catalogs WHERE name = 'ft_seafort')
        CREATE FULLTEXT CATALOG ft_seafort AS DEFAULT;

    CREATE FULLTEXT INDEX ON posts (title, excerpt, body)
        KEY INDEX PK_posts ON ft_seafort WITH CHANGE_TRACKING AUTO;
END
GO

/* ═══════════════════════════════════════════════════════════════════════════════
   SIK KULLANILAN SORGULAR — T-SQL SÖZ DİZİMİ
   ═══════════════════════════════════════════════════════════════════════════════

   -- Header menüsü (dropdown dahil):
   SELECT * FROM menu_items
   WHERE menu = N'header' AND is_active = 1
   ORDER BY COALESCE(parent_id, id),
            CASE WHEN parent_id IS NULL THEN 0 ELSE 1 END,
            sort_order;

   -- Ana sayfa hizmet kartları (LIMIT 3 yerine TOP):
   SELECT TOP (3) slug, title, excerpt, icon_svg
   FROM services WHERE is_active = 1 ORDER BY sort_order;

   -- Ana sayfa logo şeridi:
   SELECT name, logo_path, website FROM clients
   WHERE is_active = 1 AND is_featured = 1 ORDER BY sort_order;

   -- Hizmet detayı + maddeler (GROUP_CONCAT yerine STRING_AGG, 2017+):
   SELECT s.*, STRING_AGG(i.label, N'|') WITHIN GROUP (ORDER BY i.sort_order) AS items
   FROM services s
   LEFT JOIN service_items i ON i.service_id = s.id
   WHERE s.slug = @slug
   GROUP BY s.id, s.slug, s.title, s.excerpt, s.body, s.icon_svg, s.hero_image,
            s.gallery_json, s.meta_title, s.meta_description, s.sort_order,
            s.is_active, s.created_at, s.updated_at;
   -- 2016 ve altı için:
   --   STUFF((SELECT N'|' + label FROM service_items WHERE service_id = s.id
   --          ORDER BY sort_order FOR XML PATH(N''), TYPE).value(N'.', N'NVARCHAR(MAX)'), 1, 1, N'')

   -- Blog: öne çıkan yazı (yoksa en yeni):
   SELECT TOP (1) p.*, c.name AS category
   FROM posts p LEFT JOIN categories c ON c.id = p.category_id
   WHERE p.status = N'published' AND p.published_at <= SYSUTCDATETIME()
   ORDER BY p.is_featured DESC, p.published_at DESC;

   -- Blog: kategori + arama + sayfalama (LIMIT/OFFSET yerine OFFSET/FETCH):
   DECLARE @category NVARCHAR(120) = NULL, @q NVARCHAR(200) = NULL, @page INT = 1;
   SELECT p.id, p.title, p.slug, p.excerpt, p.cover_image, p.published_at,
          p.reading_minutes, c.name AS category, c.slug AS category_slug
   FROM posts p LEFT JOIN categories c ON c.id = p.category_id
   WHERE p.status = N'published' AND p.published_at <= SYSUTCDATETIME()
     AND (@category IS NULL OR c.slug = @category)
     AND (@q IS NULL OR CONTAINS((p.title, p.excerpt, p.body), @q))
   ORDER BY p.published_at DESC
   OFFSET (@page - 1) * 9 ROWS FETCH NEXT 9 ROWS ONLY;
   -- Full-Text kurulu değilse @q koşulunu şununla değiştirin:
   --   AND (@q IS NULL OR p.title LIKE N'%' + @q + N'%' OR p.excerpt LIKE N'%' + @q + N'%')

   -- Blog: ilgili yazılar:
   SELECT TOP (3) title, slug, cover_image, published_at
   FROM posts
   WHERE category_id = @cat AND id <> @id AND status = N'published'
   ORDER BY published_at DESC;

   -- Görüntülenme sayacı:
   UPDATE posts SET view_count = view_count + 1 WHERE id = @id;

   -- Panel bildirimleri:
   SELECT COUNT(*) FROM quote_requests   WHERE status = N'new';
   SELECT COUNT(*) FROM job_applications WHERE status = N'new';
   SELECT COUNT(*) FROM contact_messages WHERE is_read = 0;

   ═══════════════════════════════════════════════════════════════════════════════ */
