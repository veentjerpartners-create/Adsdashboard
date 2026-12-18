-- =========================================================================
-- SEED — de twee klanten met een live Google Ads-account
--
-- Gevonden op 2026-09-09 onder MCC 9287874539 (Veentjer):
--   5442825521  Boers & Breuer Totaalbouw   EUR  Europe/Amsterdam
--   7779088776  Rotterdamse Bouwbedrijf     EUR  Europe/Amsterdam
--
-- Alle overige waarden zijn uit de repo's teruggelezen, niet verzonnen:
--   boersbreuer.nl          G-XNK3821MV5 (100x in site/, de map die vercel.json
--                           deployt) + AW-18441189967 + formspree xbdbzdeo
--   rotterdamsebouwbedrijf.nl  G-XT5KPYD28T (28x) + formspree xykrzrye
--
-- GA4 property-ID's doorgegeven 2026-09-09:
--   boersbreuer.nl             552875366
--   rotterdamsebouwbedrijf.nl  552678280
--
-- NOG LEEG, bewust:
--   default_margin_pct   -> wacht op stap A5 (per klant, van de eigenaar zelf)
--
-- Idempotent: twee keer draaien kan geen schade doen.
-- =========================================================================

SET search_path = mi, public;

-- ---------- klanten ------------------------------------------------------

INSERT INTO client (name, slug, status, currency, timezone)
VALUES
  ('Boers & Breuer Totaalbouw', 'boers-breuer',           'active', 'EUR', 'Europe/Amsterdam'),
  ('Rotterdamse Bouwbedrijf',   'rotterdamse-bouwbedrijf','active', 'EUR', 'Europe/Amsterdam')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

-- Portaal staat uit tot fase 4. De schakelaars staan al goed voor later.
INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug IN ('boers-breuer','rotterdamse-bouwbedrijf')
ON CONFLICT (client_id) DO NOTHING;

-- ---------- websites -----------------------------------------------------
-- collector_key is de publieke sleutel die straks in mi-collect.js staat.
-- Publiek mag: hij identificeert de site, hij geeft geen toegang tot data.

INSERT INTO website (client_id, domain, label, ga4_measurement_id,
                     ga4_property_id, ads_conversion_id, formspree_endpoint,
                     collector_key)
SELECT c.id, 'boersbreuer.nl', 'Boers & Breuer',
       'G-XNK3821MV5', '552875366', 'AW-18441189967', 'xbdbzdeo',
       replace(gen_random_uuid()::text, '-', '')
FROM client c WHERE c.slug = 'boers-breuer'
ON CONFLICT (domain) DO UPDATE SET
  ga4_measurement_id = EXCLUDED.ga4_measurement_id,
  ga4_property_id    = EXCLUDED.ga4_property_id,
  ads_conversion_id  = EXCLUDED.ads_conversion_id,
  formspree_endpoint = EXCLUDED.formspree_endpoint;

INSERT INTO website (client_id, domain, label, ga4_measurement_id,
                     ga4_property_id, formspree_endpoint, collector_key)
SELECT c.id, 'rotterdamsebouwbedrijf.nl', 'Rotterdamse Bouwbedrijf',
       'G-XT5KPYD28T', '552678280', 'xykrzrye',
       replace(gen_random_uuid()::text, '-', '')
FROM client c WHERE c.slug = 'rotterdamse-bouwbedrijf'
ON CONFLICT (domain) DO UPDATE SET
  ga4_measurement_id = EXCLUDED.ga4_measurement_id,
  ga4_property_id    = EXCLUDED.ga4_property_id,
  formspree_endpoint = EXCLUDED.formspree_endpoint;

-- Onderhoudsbedrijf AZD (2026-10-05): geen Google Ads, geen GA4. Alleen de
-- collector, voor WhatsApp-, bel- en mailkliks; het formulier komt per mail.
-- De sleutel staat vast omdat hij al in js/mi-collect.js van de site staat.
INSERT INTO client (name, slug, status, currency, timezone)
VALUES ('Onderhoudsbedrijf AZD', 'azd-onderhoudsbedrijf', 'active', 'EUR', 'Europe/Amsterdam')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug = 'azd-onderhoudsbedrijf'
ON CONFLICT (client_id) DO NOTHING;

INSERT INTO website (client_id, domain, label, formspree_endpoint, collector_key)
SELECT c.id, 'onderhoudsbedrijf-azd.nl', 'Onderhoudsbedrijf AZD', 'xqpaelpd',
       'a77bd89712494375bb0080c023271793'
FROM client c WHERE c.slug = 'azd-onderhoudsbedrijf'
ON CONFLICT (domain) DO UPDATE SET formspree_endpoint = EXCLUDED.formspree_endpoint;

-- ---------- Google Ads-accounts -----------------------------------------
-- De sync vult naam, valuta, tijdzone en status bij; hier leggen we alleen
-- vast welk account bij welke klant hoort. Dat blijft een bewuste keuze.

INSERT INTO ads_account (customer_id, descriptive_name, currency_code, time_zone,
                         is_manager, manager_customer_id, client_id)
VALUES ('9287874539', 'Veentjer', 'EUR', 'Europe/Amsterdam', true, NULL, NULL)
ON CONFLICT (customer_id) DO UPDATE SET is_manager = true;

INSERT INTO ads_account (customer_id, descriptive_name, currency_code, time_zone,
                         is_manager, manager_customer_id, client_id)
SELECT '5442825521', 'Boers & Breuer Totaalbouw', 'EUR', 'Europe/Amsterdam',
       false, '9287874539', c.id
FROM client c WHERE c.slug = 'boers-breuer'
ON CONFLICT (customer_id) DO UPDATE SET client_id = EXCLUDED.client_id;

INSERT INTO ads_account (customer_id, descriptive_name, currency_code, time_zone,
                         is_manager, manager_customer_id, client_id)
SELECT '7779088776', 'Rotterdamse Bouwbedrijf', 'EUR', 'Europe/Amsterdam',
       false, '9287874539', c.id
FROM client c WHERE c.slug = 'rotterdamse-bouwbedrijf'
ON CONFLICT (customer_id) DO UPDATE SET client_id = EXCLUDED.client_id;

-- ---------- controle -----------------------------------------------------

SELECT c.name AS klant,
       w.domain,
       w.ga4_measurement_id,
       w.ga4_property_id,
       c.default_margin_pct   AS marge_nog_leeg,
       a.customer_id          AS ads_account,
       w.collector_key
FROM client c
LEFT JOIN website     w ON w.client_id = c.id
LEFT JOIN ads_account a ON a.client_id = c.id
ORDER BY c.name;

-- ---------- Venix Kozijnen (25-10-2026) ----------------------------------
-- Handelsnaam van Boers & Breuer: zelfde klant en zelfde Ads-account
-- (5442825521, AW-18441189967). Campagnes 'Venix | Search | ...'.
-- Snippet staat met OPSLAG_NA_TOESTEMMING = true (cookiemelding 'vx-cookies').
INSERT INTO website (client_id, domain, label, ads_conversion_id, formspree_endpoint, collector_key, timezone)
SELECT c.id, 'venixkozijnen.nl', 'Venix Kozijnen', 'AW-18441189967', 'mppqygdp',
       replace(gen_random_uuid()::text, '-', ''), 'Europe/Amsterdam'
FROM client c WHERE c.slug = 'boers-breuer'
ON CONFLICT (domain) DO NOTHING;

-- ---------- Gimeven (28-10-2026) -----------------------------------------
-- Eigen bureau (gimeven.com.br, Next.js op Vercel). Ads-account 914-611-8684
-- rekent in EUR (zo aangemaakt), campagnes richten op SP + SC in Brazilie.
-- Conversietag AW-18542076365 (formulier, WhatsApp-klik, telefoonklik).
-- Snippet met OPSLAG_NA_TOESTEMMING = true (cookiemelding 'gv-cookies', LGPD).
-- De sleutel staat vast omdat hij al in public/js/mi-collect.js van de site staat.
INSERT INTO client (name, slug, status, currency, timezone)
VALUES ('Gimeven', 'gimeven', 'active', 'EUR', 'America/Sao_Paulo')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug = 'gimeven'
ON CONFLICT (client_id) DO NOTHING;

INSERT INTO website (client_id, domain, label, ads_conversion_id, formspree_endpoint, collector_key, timezone)
SELECT c.id, 'gimeven.com.br', 'Gimeven', 'AW-18542076365', 'xwvglpgr',
       '32cd429f40a047da97470fd9a72a3974', 'America/Sao_Paulo'
FROM client c WHERE c.slug = 'gimeven'
ON CONFLICT (domain) DO NOTHING;

INSERT INTO ads_account (customer_id, descriptive_name, currency_code, time_zone,
                         is_manager, manager_customer_id, client_id)
SELECT '9146118684', 'Gimeven', 'EUR', 'Europe/Amsterdam', false, '9287874539', c.id
FROM client c WHERE c.slug = 'gimeven'
ON CONFLICT (customer_id) DO UPDATE SET client_id = EXCLUDED.client_id;

-- ---------- YAST Digital (28-10-2026) ------------------------------------
-- Eigen bureau, Mexico (yastdigital.com, Next.js op Vercel). Ads-account
-- 358-589-9996 rekent in EUR (zo aangemaakt), campagne exact op websitebouw MX.
-- Conversietag AW-18542242372 (formulier, WhatsApp-klik, telefoonklik).
-- Snippet met OPSLAG_NA_TOESTEMMING = true (cookiemelding 'yast-cookies', LFPDPPP).
-- Formspree-endpoint gedeeld met Gimeven (xwvglpgr); _subject "YAST · ..." onderscheidt.
-- De sleutel staat vast omdat hij al in public/js/mi-collect.js van de site staat.
INSERT INTO client (name, slug, status, currency, timezone)
VALUES ('YAST Digital', 'yast', 'active', 'EUR', 'America/Mexico_City')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug = 'yast'
ON CONFLICT (client_id) DO NOTHING;

INSERT INTO website (client_id, domain, label, ads_conversion_id, formspree_endpoint, collector_key, timezone)
SELECT c.id, 'yastdigital.com', 'YAST Digital', 'AW-18542242372', 'xwvglpgr',
       '731baae0f13c06e0aef04ac0f7e63c66', 'America/Mexico_City'
FROM client c WHERE c.slug = 'yast'
ON CONFLICT (domain) DO NOTHING;

INSERT INTO ads_account (customer_id, descriptive_name, currency_code, time_zone,
                         is_manager, manager_customer_id, client_id)
SELECT '3585899996', 'YAST Digital', 'EUR', 'Europe/Amsterdam', false, '9287874539', c.id
FROM client c WHERE c.slug = 'yast'
ON CONFLICT (customer_id) DO UPDATE SET client_id = EXCLUDED.client_id;

-- ---------- Veentjer Agency (2-11-2026) ----------------------------------
-- Eigen bureau NL (veentjeragency.com, Next.js App Router op Vercel). Collector via
-- app/api/collect/route.js + lib/mi-collect-handler.js; snippet met
-- OPSLAG_NA_TOESTEMMING = true (cookie 'veentjer_consent' {analytics, marketing}).
-- Formspree mvkpnvjy. Alleen MI_SUPABASE_KEY hoeft in Vercel; URL, sleutel en
-- origin staan als standaardwaarde in de handler.
INSERT INTO client (name, slug, status, currency, timezone)
VALUES ('Veentjer Agency', 'veentjer', 'active', 'EUR', 'Europe/Amsterdam')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug = 'veentjer'
ON CONFLICT (client_id) DO NOTHING;

INSERT INTO website (client_id, domain, label, formspree_endpoint, collector_key, timezone)
SELECT c.id, 'veentjeragency.com', 'Veentjer Agency', 'mvkpnvjy',
       '367906b524dd571ffb20445917b5c6ba', 'Europe/Amsterdam'
FROM client c WHERE c.slug = 'veentjer'
ON CONFLICT (domain) DO NOTHING;

-- ---------- COP Bouwbedrijf (2-11-2026) ----------------------------------
-- Installatiebedrijf utiliteitsbouw (copbouwbedrijf.nl, statische HTML op Vercel,
-- NL + /en). Geen Google Ads, geen GA4, geen cookiemelding: snippet met
-- OPSLAG_NA_TOESTEMMING = true, dus cookieloos tellen. Meet WhatsApp-, bel- en
-- mailkliks en het contactformulier (na geslaagde Formspree-verzending).
-- De sleutel staat vast omdat hij al in js/mi-collect.js van de site staat.
INSERT INTO client (name, slug, status, currency, timezone)
VALUES ('COP Bouwbedrijf', 'cop-bouwbedrijf', 'active', 'EUR', 'Europe/Amsterdam')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug = 'cop-bouwbedrijf'
ON CONFLICT (client_id) DO NOTHING;

INSERT INTO website (client_id, domain, label, formspree_endpoint, collector_key, timezone)
SELECT c.id, 'copbouwbedrijf.nl', 'COP Bouwbedrijf', 'xnpnwvkv',
       '3a8fd38c6b289b2734c228f93701ec04', 'Europe/Amsterdam'
FROM client c WHERE c.slug = 'cop-bouwbedrijf'
ON CONFLICT (domain) DO NOTHING;

-- ---------- ZD Sloop-Grondwerken (4-11-2026) --------------------------------
-- Sloop- en grondwerk in Noord-Nederland (zdsloopwerken.nl, statische HTML op
-- Vercel). Geen Google Ads, geen GA4, geen cookiemelding: snippet met
-- OPSLAG_NA_TOESTEMMING = true, dus cookieloos tellen. Meet bel- en mailkliks en
-- de formulieren (na geslaagde Formspree-verzending).
-- De sleutel staat vast omdat hij al in js/mi-collect.js van de site staat.
INSERT INTO client (name, slug, status, currency, timezone)
VALUES ('ZD Sloop-Grondwerken', 'zd-sloop-grondwerken', 'active', 'EUR', 'Europe/Amsterdam')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug = 'zd-sloop-grondwerken'
ON CONFLICT (client_id) DO NOTHING;

INSERT INTO website (client_id, domain, label, formspree_endpoint, collector_key, timezone)
SELECT c.id, 'zdsloopwerken.nl', 'ZD Sloop-Grondwerken', 'xqpedydg',
       '13be810edf848935f754792f48560c24', 'Europe/Amsterdam'
FROM client c WHERE c.slug = 'zd-sloop-grondwerken'
ON CONFLICT (domain) DO NOTHING;

-- ---------- De Beton Expert B.V. (18-12-2026) -------------------------------
-- Betonbedrijf in Kerkrade (debetonexpert.nl, statische HTML op Vercel),
-- werkgebied Limburg en Oost-Brabant. Nog geen GA4 en geen cookiemelding:
-- snippet met OPSLAG_NA_TOESTEMMING = true, dus cookieloos tellen. Meet
-- WhatsApp-, bel- en mailkliks en het offerteformulier (na geslaagde
-- Formspree-verzending). Google Ads-account volgt (test Noord-Brabant, start
-- januari 2027); dan komt ads_account + ads_conversion_id erbij.
-- De sleutel staat vast omdat hij al in js/mi-collect.js van de site staat.
INSERT INTO client (name, slug, status, currency, timezone)
VALUES ('De Beton Expert B.V.', 'de-beton-expert', 'active', 'EUR', 'Europe/Amsterdam')
ON CONFLICT (slug) DO UPDATE SET name = EXCLUDED.name;

INSERT INTO client_portal_settings (client_id, portal_enabled)
SELECT id, false FROM client WHERE slug = 'de-beton-expert'
ON CONFLICT (client_id) DO NOTHING;

INSERT INTO website (client_id, domain, label, formspree_endpoint, collector_key, timezone)
SELECT c.id, 'debetonexpert.nl', 'De Beton Expert', 'xqerlnzg',
       '2934b77b143af706ce5ede2315b65928', 'Europe/Amsterdam'
FROM client c WHERE c.slug = 'de-beton-expert'
ON CONFLICT (domain) DO NOTHING;
