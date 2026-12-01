-- =====================================================================
--  Távközlési cégek nyilvántartása – Adatbázisok beadandó
--  ORACLE verzió (Oracle APEX SQL Workshop / SQL Developer)
--  Készítette: Spirkó Balázs (LSAFFI)
--  (A cégnevek és adatok fiktívek.)
-- =====================================================================

-- Régi táblák/nézet törlése, ha léteznek (hiba nélkül fut, ha nincsenek)
BEGIN
  FOR v IN (SELECT view_name FROM user_views WHERE view_name = 'AKTIV_ELOFIZETESEK') LOOP
    EXECUTE IMMEDIATE 'DROP VIEW ' || v.view_name;
  END LOOP;
  FOR t IN (SELECT table_name FROM user_tables
            WHERE table_name IN ('SZAMLA','ELOFIZETES','UGYFEL','CSOMAG',
                                 'BAZISALLOMAS','ALKALMAZOTT','CEG')) LOOP
    EXECUTE IMMEDIATE 'DROP TABLE "' || t.table_name || '" CASCADE CONSTRAINTS PURGE';
  END LOOP;
END;
/

-- ---------------------------------------------------------------------
-- 1. Távközlési cégek
-- ---------------------------------------------------------------------
CREATE TABLE ceg (
    ceg_id        INTEGER       PRIMARY KEY,
    nev           VARCHAR2(100 CHAR)  NOT NULL UNIQUE,
    adoszam       CHAR(13)      NOT NULL UNIQUE,      -- 12345678-1-23
    szekhely      VARCHAR2(100 CHAR)  NOT NULL,
    alapitas_eve  INTEGER       CHECK (alapitas_eve BETWEEN 1850 AND 2100),
    weboldal      VARCHAR2(100 CHAR)
);

-- ---------------------------------------------------------------------
-- 2. Alkalmazottak (cég 1 : N alkalmazott)
-- ---------------------------------------------------------------------
CREATE TABLE alkalmazott (
    alkalmazott_id INTEGER       PRIMARY KEY,
    ceg_id         INTEGER       NOT NULL,
    nev            VARCHAR2(100 CHAR)  NOT NULL,
    beosztas       VARCHAR2(50 CHAR)   NOT NULL,
    havi_fizetes   INTEGER       NOT NULL CHECK (havi_fizetes > 0),
    belepes_datum  DATE          NOT NULL,
    FOREIGN KEY (ceg_id) REFERENCES ceg(ceg_id) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 3. Bázisállomások (cég 1 : N bázisállomás)
-- ---------------------------------------------------------------------
CREATE TABLE bazisallomas (
    allomas_id      INTEGER      PRIMARY KEY,
    ceg_id          INTEGER      NOT NULL,
    varos           VARCHAR2(60 CHAR)  NOT NULL,
    technologia     VARCHAR2(3 CHAR)   NOT NULL CHECK (technologia IN ('2G','3G','4G','5G')),
    uzembe_helyezes DATE         NOT NULL,
    FOREIGN KEY (ceg_id) REFERENCES ceg(ceg_id) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 4. Szolgáltatási csomagok (cég 1 : N csomag)
-- ---------------------------------------------------------------------
CREATE TABLE csomag (
    csomag_id     INTEGER       PRIMARY KEY,
    ceg_id        INTEGER       NOT NULL,
    nev           VARCHAR2(60 CHAR)   NOT NULL,
    tipus         VARCHAR2(20 CHAR)   NOT NULL
                  CHECK (tipus IN ('mobil','otthoni_internet','tv','vezetekes')),
    havidij       INTEGER       NOT NULL CHECK (havidij >= 0),   -- Ft
    adatkeret_gb  INTEGER       CHECK (adatkeret_gb IS NULL OR adatkeret_gb > 0), -- NULL = korlátlan / nem értelmezett
    UNIQUE (ceg_id, nev),
    FOREIGN KEY (ceg_id) REFERENCES ceg(ceg_id) ON DELETE CASCADE
);

-- ---------------------------------------------------------------------
-- 5. Ügyfelek
-- ---------------------------------------------------------------------
CREATE TABLE ugyfel (
    ugyfel_id    INTEGER       PRIMARY KEY,
    nev          VARCHAR2(100 CHAR)  NOT NULL,
    tipus        VARCHAR2(10 CHAR)   NOT NULL CHECK (tipus IN ('lakossagi','uzleti')),
    email        VARCHAR2(100 CHAR)  NOT NULL UNIQUE,
    telefonszam  VARCHAR2(20 CHAR),
    varos        VARCHAR2(60 CHAR)   NOT NULL
);

-- ---------------------------------------------------------------------
-- 6. Előfizetések (ügyfél N : M csomag kapcsolótábla, attribútumokkal)
-- ---------------------------------------------------------------------
CREATE TABLE elofizetes (
    elofizetes_id  INTEGER  PRIMARY KEY,
    ugyfel_id      INTEGER  NOT NULL,
    csomag_id      INTEGER  NOT NULL,
    kezdet         DATE     NOT NULL,
    vege           DATE,                       -- NULL = aktív
    CHECK (vege IS NULL OR vege >= kezdet),
    FOREIGN KEY (ugyfel_id) REFERENCES ugyfel(ugyfel_id),
    FOREIGN KEY (csomag_id) REFERENCES csomag(csomag_id)
);

-- ---------------------------------------------------------------------
-- 7. Számlák (előfizetés 1 : N számla)
-- ---------------------------------------------------------------------
CREATE TABLE szamla (
    szamla_id      INTEGER   PRIMARY KEY,
    elofizetes_id  INTEGER   NOT NULL,
    kiallitas      DATE      NOT NULL,
    hatarido       DATE      NOT NULL,
    osszeg         INTEGER   NOT NULL CHECK (osszeg >= 0),
    fizetve        SMALLINT  DEFAULT 0 NOT NULL CHECK (fizetve IN (0,1)),
    CHECK (hatarido >= kiallitas),
    FOREIGN KEY (elofizetes_id) REFERENCES elofizetes(elofizetes_id) ON DELETE CASCADE
);

CREATE INDEX idx_elofizetes_ugyfel ON elofizetes(ugyfel_id);
CREATE INDEX idx_szamla_fizetve    ON szamla(fizetve);

-- =====================================================================
--  MINTAADATOK
-- =====================================================================
INSERT INTO ceg VALUES (1, 'TeleNova Zrt.',     '11111111-2-41', 'Budapest', 1991, 'www.telenova.hu');
INSERT INTO ceg VALUES (2, 'Hullám Mobil Kft.', '22222222-2-44', 'Budapest', 2004, 'www.hullammobil.hu');
INSERT INTO ceg VALUES (3, 'Kábelnet Nyrt.',    '33333333-2-05', 'Miskolc',  1998, 'www.kabelnet.hu');
INSERT INTO ceg VALUES (4, 'AlföldCom Kft.',    '44444444-2-06', 'Szeged',   2012, NULL);
INSERT INTO ceg VALUES (5, 'SkyLink Hungary Kft.', '55555555-2-42', 'Debrecen', 2025, 'www.skylink.example');

INSERT INTO alkalmazott VALUES (1, 1, 'Kovács Anna',    'hálózatmérnök',      780000, DATE '2018-03-01');
INSERT INTO alkalmazott VALUES (2, 1, 'Szabó Péter',    'ügyfélszolgálatos',  420000, DATE '2021-06-15');
INSERT INTO alkalmazott VALUES (3, 2, 'Tóth Gergely',   'értékesítő',         510000, DATE '2019-09-01');
INSERT INTO alkalmazott VALUES (4, 2, 'Nagy Eszter',    'hálózatmérnök',      820000, DATE '2016-01-10');
INSERT INTO alkalmazott VALUES (5, 3, 'Horváth Bence',  'technikus',          470000, DATE '2020-02-03');
INSERT INTO alkalmazott VALUES (6, 3, 'Varga Lilla',    'ügyfélszolgálatos',  405000, DATE '2023-04-17');
INSERT INTO alkalmazott VALUES (7, 4, 'Kiss Dániel',    'ügyvezető',          950000, DATE '2012-05-01');

INSERT INTO bazisallomas VALUES (1, 1, 'Budapest', '5G', DATE '2021-04-12');
INSERT INTO bazisallomas VALUES (2, 1, 'Debrecen', '4G', DATE '2015-08-30');
INSERT INTO bazisallomas VALUES (3, 1, 'Miskolc',  '5G', DATE '2023-02-20');
INSERT INTO bazisallomas VALUES (4, 2, 'Budapest', '5G', DATE '2022-01-05');
INSERT INTO bazisallomas VALUES (5, 2, 'Pécs',     '4G', DATE '2017-11-11');
INSERT INTO bazisallomas VALUES (6, 2, 'Győr',     '3G', DATE '2009-06-01');
INSERT INTO bazisallomas VALUES (7, 3, 'Miskolc',  '4G', DATE '2016-07-07');
INSERT INTO bazisallomas VALUES (8, 4, 'Szeged',   '4G', DATE '2014-03-15');

INSERT INTO csomag VALUES (1, 1, 'Nova S',          'mobil',            4990,   10);
INSERT INTO csomag VALUES (2, 1, 'Nova Max',        'mobil',            9990,   NULL);
INSERT INTO csomag VALUES (3, 1, 'Nova Otthon 1G',  'otthoni_internet', 8990,   NULL);
INSERT INTO csomag VALUES (4, 2, 'Hullám Start',    'mobil',            3490,   5);
INSERT INTO csomag VALUES (5, 2, 'Hullám Pro',      'mobil',            7490,   50);
INSERT INTO csomag VALUES (6, 3, 'Kábel TV Alap',   'tv',               4500,   NULL);
INSERT INTO csomag VALUES (7, 3, 'Kábel Net 500',   'otthoni_internet', 6990,   NULL);
INSERT INTO csomag VALUES (8, 4, 'Alföld Vonal',    'vezetekes',        2490,   NULL);
INSERT INTO csomag VALUES (9, 5, 'SkyLink Műhold',  'otthoni_internet', 11990,  NULL);

INSERT INTO ugyfel VALUES (1, 'Molnár Ádám',      'lakossagi', 'molnar.adam@example.com',   '+36301234567', 'Miskolc');
INSERT INTO ugyfel VALUES (2, 'Balogh Réka',      'lakossagi', 'balogh.reka@example.com',   '+36209876543', 'Budapest');
INSERT INTO ugyfel VALUES (3, 'Fekete Bt.',       'uzleti',    'iroda@feketebt.example',    '+3612345678',  'Budapest');
INSERT INTO ugyfel VALUES (4, 'Papp Zoltán',      'lakossagi', 'papp.zoltan@example.com',   '+36701112233', 'Szeged');
INSERT INTO ugyfel VALUES (5, 'Lakatos Nóra',     'lakossagi', 'lakatos.nora@example.com',  NULL,           'Pécs');
INSERT INTO ugyfel VALUES (6, 'Zöld Építő Kft.',  'uzleti',    'info@zoldepito.example',    '+3646555666',  'Miskolc');
INSERT INTO ugyfel VALUES (7, 'Simon Gábor',      'lakossagi', 'simon.gabor@example.com',   '+36305554444', 'Eger');

INSERT INTO elofizetes VALUES (1, 1, 1, DATE '2023-01-01', NULL);
INSERT INTO elofizetes VALUES (2, 1, 7, DATE '2022-05-10', NULL);
INSERT INTO elofizetes VALUES (3, 2, 2, DATE '2021-09-01', NULL);
INSERT INTO elofizetes VALUES (4, 3, 5, DATE '2020-03-15', DATE '2024-03-14');
INSERT INTO elofizetes VALUES (5, 3, 3, DATE '2024-03-15', NULL);
INSERT INTO elofizetes VALUES (6, 4, 8, DATE '2019-07-01', NULL);
INSERT INTO elofizetes VALUES (7, 5, 4, DATE '2024-02-01', NULL);
INSERT INTO elofizetes VALUES (8, 6, 2, DATE '2023-06-01', NULL);
INSERT INTO elofizetes VALUES (9, 6, 7, DATE '2023-06-01', NULL);

INSERT INTO szamla VALUES (1, 1, DATE '2026-09-01', DATE '2026-09-15', 4990, 1);
INSERT INTO szamla VALUES (2, 1, DATE '2026-10-01', DATE '2026-10-15', 4990, 1);
INSERT INTO szamla VALUES (3, 2, DATE '2026-10-01', DATE '2026-10-15', 6990, 0);
INSERT INTO szamla VALUES (4, 3, DATE '2026-10-01', DATE '2026-10-15', 9990, 1);
INSERT INTO szamla VALUES (5, 5, DATE '2026-10-01', DATE '2026-10-15', 8990, 1);
INSERT INTO szamla VALUES (6, 6, DATE '2026-10-01', DATE '2026-10-15', 2490, 0);
INSERT INTO szamla VALUES (7, 7, DATE '2026-10-01', DATE '2026-10-15', 3490, 1);
INSERT INTO szamla VALUES (8, 8, DATE '2026-10-01', DATE '2026-10-15', 9990, 0);
INSERT INTO szamla VALUES (9, 9, DATE '2026-10-01', DATE '2026-10-15', 6990, 1);

-- =====================================================================
--  NÉZET
-- =====================================================================
-- Aktív előfizetések áttekintése
CREATE VIEW aktiv_elofizetesek AS
SELECT u.nev    AS ugyfel,
       c.nev    AS ceg,
       cs.nev   AS csomag,
       cs.havidij,
       e.kezdet
FROM elofizetes e
JOIN ugyfel u  ON u.ugyfel_id  = e.ugyfel_id
JOIN csomag cs ON cs.csomag_id = e.csomag_id
JOIN ceg c     ON c.ceg_id     = cs.ceg_id
WHERE e.vege IS NULL;

-- =====================================================================
--  LEKÉRDEZÉSEK (1-5: egyszerű SELECT, 6-8: JOIN)
-- =====================================================================

-- 1. Az összes cég adatai (SELECT *)
SELECT *
FROM ceg;

-- 2. Az ügyfelek neve és városa, név szerint rendezve (SELECT, ORDER BY)
SELECT nev, varos
FROM ugyfel
ORDER BY nev;

-- 3. Az 5000 Ft-nál drágább csomagok (WHERE)
SELECT nev, tipus, havidij
FROM csomag
WHERE havidij > 5000
ORDER BY havidij DESC;

-- 4. A 2019 és 2021 között belépett alkalmazottak (WHERE, BETWEEN)
SELECT nev, beosztas, belepes_datum
FROM alkalmazott
WHERE belepes_datum BETWEEN DATE '2019-01-01' AND DATE '2021-12-31'
ORDER BY belepes_datum;

-- 5. Városok, ahol van ügyfél vagy bázisállomás (UNION)
SELECT varos FROM ugyfel
UNION
SELECT varos FROM bazisallomas
ORDER BY varos;

-- 6. Az 5G-s bázisállomással rendelkező cégek (JOIN)
SELECT DISTINCT c.nev
FROM ceg c
JOIN bazisallomas b ON c.ceg_id = b.ceg_id
WHERE b.technologia = '5G';

-- 7. A budapesti ügyfelek előfizetett csomagjai és szolgáltatóik (több JOIN)
SELECT u.nev AS ugyfel, cs.nev AS csomag, c.nev AS ceg
FROM ugyfel u
JOIN elofizetes e ON u.ugyfel_id = e.ugyfel_id
JOIN csomag cs   ON e.csomag_id = cs.csomag_id
JOIN ceg c       ON cs.ceg_id   = c.ceg_id
WHERE u.varos = 'Budapest';

-- 8. A kifizetetlen számlák ügyfél szerint (JOIN + WHERE)
SELECT u.nev AS ugyfel, s.osszeg, s.hatarido
FROM ugyfel u
JOIN elofizetes e ON u.ugyfel_id = e.ugyfel_id
JOIN szamla s     ON e.elofizetes_id = s.elofizetes_id
WHERE s.fizetve = 0
ORDER BY s.osszeg DESC;

COMMIT;
