-- (DEFICIENCIES) Kontakte paDQM (TOP 25)
-- Generated: 16.03.2026 09:17:25
-- Prüfungen: 22
-- Regeln: 165 (aktiv: 38, inaktiv: 127)
-- 
--   Block 1: ADDRESS_NAME (1-3) (Kontaktname) (1 aktiv / 4 inaktiv)
--   Block 2: ADDRESS_STREET (Straßenname) (1 aktiv / 4 inaktiv)
--   Block 3: ADDRESS_STREET_NO (Hausnummer) (0 aktiv / 5 inaktiv)
--   Block 4: ADDRESS_Z_I_P_CODE (Postleitzahl) (34 aktiv / 0 inaktiv)
--   Block 5: ADDRESS_CITY (Ort) (1 aktiv / 4 inaktiv)
--   Block 6: ADDRESS_COUNTRY (Land) (1 aktiv / 2 inaktiv)
--   Block 7: ADDRESS_STATE (Bundesland) (0 aktiv / 8 inaktiv)
--   Block 8: ADDRESS_E_MAIL (E-Mail) (0 aktiv / 5 inaktiv)
--   Block 9: ADDRESS_TELEPHONE (Telefon) (0 aktiv / 5 inaktiv)
--   Block 10: ADDRESS_U_R_L (Website) (0 aktiv / 5 inaktiv)
--   Block 11: ADDRESS_SEARCH_TERM (Suchbegriff - Adresse) (0 aktiv / 5 inaktiv)
--   Block 12: CONTACT_CHANGE_DATE (Änderungsdatum) (0 aktiv / 7 inaktiv)
--   Block 13: CONTACT_CHANGE_USER (Änderungsbenutzer) (0 aktiv / 7 inaktiv)
--   Block 14: CONTACT_CREATION_DATE (Erstellungsdatum) (0 aktiv / 7 inaktiv)
--   Block 15: CONTACT_CREATION_USER (Erstellungsbenutzer) (0 aktiv / 7 inaktiv)
--   Block 16: CONTACT_CREDIT_TERMS_DESC (Zahlungsbedingungen) (0 aktiv / 4 inaktiv)
--   Block 17: CONTACT_INDUSTRY (Branche) (0 aktiv / 7 inaktiv)
--   Block 18: CONTACT_NAME (Kontaktname) (0 aktiv / 10 inaktiv)
--   Block 19: CONTACT_PRICE_GROUP (Preisgruppe) (0 aktiv / 7 inaktiv)
--   Block 20: CONTACT_SEARCH_TERM (Suchbegriff Kontakt) (0 aktiv / 9 inaktiv)
--   Block 21: CONTACT_SELECTION (Selektion) (0 aktiv / 7 inaktiv)
--   Block 22: CONTACT_SPECIALIST (Sachbearbeiter) (0 aktiv / 8 inaktiv)
WITH customer_contact_source AS (
    SELECT
        company,
        MASTER_DATA_SUB_TYPE,
		contact_i_d,					-- #ERP-Origin: VC_Interessent.Interessent
		address_i_d,					-- #ERP-Origin: S_Adresse.AdressNr
		contact_customer_i_d,			-- #ERP-Origin: VC_Interessent.Kunde
		contact_adress_no,				-- #ERP-Origin: VC_Interessent.AdressNr
		contact_association,			-- #ERP-Origin: VC_Interessent.Verband
		contact_change_date,			-- #ERP-Origin: VC_Interessent.AenderungDatum
		contact_change_user,			-- #ERP-Origin: VC_Interessent.AenderungBenutzer
		contact_company_group,			-- #ERP-Origin: VC_Interessent.Konzern
		contact_creation_date,			-- #ERP-Origin: VC_Interessent.AnlageDatum
		contact_creation_user,			-- #ERP-Origin: VC_Interessent.AnlageBenutzer
		contact_credit_terms,			-- #ERP-Origin: VC_Interessent.ZahlungsZiel
		contact_credit_terms_desc,		-- #ERP-Origin: S_ZahlZielSpr.Bezeichnung
		contact_discount_group,			-- #ERP-Origin: VC_Interessent.Rabattgruppe
		contact_discount_visible,		-- #ERP-Origin: VC_Interessent.RabattArt
		contact_industry,				-- #ERP-Origin: VC_Interessent.Branche
		contact_language,				-- #ERP-Origin: VC_Interessent.Sprache
		contact_name,					-- #ERP-Origin: S_Adresse.Name1
		contact_o_i_d,					-- #ERP-Origin: VC_Interessent.VC_Interessent_Obj
		contact_payment_method,			-- #ERP-Origin: VC_Interessent.ZahlungsArt
		contact_payment_method_desc,	-- #ERP-Origin: ACM SB_PaymentMethods_desc
		contact_price_group,			-- #ERP-Origin: VC_Interessent.PreisGruppe
		contact_search_term,			-- #ERP-Origin: VC_Interessent.Suchbegriff
		contact_selection,				-- #ERP-Origin: VC_Interessent.Selektion
		contact_shipping_type,			-- #ERP-Origin: VC_Interessent.VersandArt
		contact_shipping_type_desc,		-- #ERP-Origin: S_VersandArtSpr.Bezeichnung
		contact_specialist,				-- #ERP-Origin: VC_Interessent.Sachbearbeiter
		contact_work_group,				-- #ERP-Origin: VC_Interessent.VerteilerGruppe
		contact_z_i_p,					-- #ERP-Origin: VC_Interessent.PLZ
		address_box,					-- #ERP-Origin: S_Adresse.Postfach
		address_city,					-- #ERP-Origin: S_Adresse.Ort
		address_country,				-- #ERP-Origin: S_Adresse.Staat
		address_e_mail,					-- #ERP-Origin: S_Adresse.EMail
		address_first_name,				-- #ERP-Origin: S_Adresse.Vorname
		address_name,					-- #ERP-Origin: S_Adresse.Name1
		address_name2,					-- #ERP-Origin: S_Adresse.Name2
		address_name3,					-- #ERP-Origin: S_Adresse.Name3
		address_o_i_d,					-- #ERP-Origin: S_Adresse.S_Adresse_Obj
		address_search_term,			-- #ERP-Origin: S_Adresse.Suchbegriff
		address_state,					-- #ERP-Origin: S_Adresse.Bundesland
		address_street,					-- #ERP-Origin: S_Adresse.Strasse
		address_street_no,				-- #ERP-Origin: S_Adresse.Hausnummer
		address_telephone,				-- #ERP-Origin: S_Adresse.Telefon
		address_u_r_l,					-- #ERP-Origin: S_Adresse.HomePage
		address_z_i_p_box,				-- #ERP-Origin: S_Adresse.PLZ_Postfach
		address_z_i_p_code,				-- #ERP-Origin: S_Adresse.PLZ
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                COALESCE(ADDRESS_NAME,  '') || ' ' || 
                COALESCE(ADDRESS_NAME2, '') || ' ' || 
                COALESCE(ADDRESS_NAME3, '')
            ) WITH ' '
        ) AS FULLNAME_T,
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                MASTER_DATA_SUB_TYPE || 
                '|<Firma>' || COMPANY || 
                '|<Kunde>' || contact_customer_i_d ||
                '|<AdressNr>' || contact_adress_no ||
                '|<Verband>' || contact_association ||
                '|<AenderungDatum>' || contact_change_date ||
                '|<AenderungBenutzer>' || contact_change_user ||
                '|<Konzern>' || contact_company_group ||
                '|<AnlageDatum>' || contact_creation_date ||
                '|<AnlageBenutzer>' || contact_creation_user ||
                '|<ZahlungsZiel>' || contact_credit_terms ||
                '|<Rabattgruppe>' || contact_discount_group ||
                '|<RabattArt>' || contact_discount_visible ||
                '|<Branche>' || contact_industry ||
                '|<Sprache>' || contact_language ||
                '|<Name1>' || contact_name ||
                '|<VC_Interessent_Obj>' || contact_o_i_d ||
                '|<ZahlungsArt>' || contact_payment_method ||
                '|<PreisGruppe>' || contact_price_group ||
                '|<Suchbegriff>' || contact_search_term ||
                '|<Selektion>' || contact_selection ||
                '|<VersandArt>' || contact_shipping_type ||
                '|<Sachbearbeiter>' || contact_specialist ||
                '|<VerteilerGruppe>' || contact_work_group ||
                '|<PLZ>' || contact_z_i_p ||
                '|<Postfach>' || address_box ||
                '|<Ort>' || address_city ||
                '|<Staat>' || address_country ||
                '|<EMail>' || address_e_mail ||
                '|<Vorname>' || address_first_name ||
                '|<Name1>' || address_name ||
                '|<Name2>' || address_name2 ||
                '|<Name3>' || address_name3 ||
                '|<S_Adresse_Obj>' || address_o_i_d ||
                '|<Suchbegriff>' || address_search_term ||
                '|<Bundesland>' || address_state ||
                '|<Strasse>' || address_street ||
                '|<Hausnummer>' || address_street_no ||
                '|<Telefon>' || address_telephone ||
                '|<HomePage>' || address_u_r_l ||
                '|<PLZ_Postfach>' || address_z_i_p_box ||
                '|<PLZ>' || address_z_i_p_code
            ) WITH ' '
        ) AS FULL_T
    FROM
        $schema.$table
    WHERE
        TRIM(UPPER(MASTER_DATA_SUB_TYPE)) = 'CONTACT'
),
-- ----------------------------------------------------------------------------
-- CTE 2: PROZESSRELEVANTE KUNDEN (process_source)
-- Identifiziert Kunden, die in Geschäftsprozessen tatsächlich verwendet werden
-- ----------------------------------------------------------------------------
process_source AS (
    SELECT DISTINCT
        TRIM(CAST(COMPANY AS NVARCHAR(256))) AS COMPANY,
        TRIM(CAST(CUSTOMER_I_D AS NVARCHAR(256))) AS CUSTOMER_I_D
    FROM
        $schema."pa_export"
    WHERE
        CUSTOMER_I_D IS NOT NULL
),

-- ----------------------------------------------------------------------------
-- CTE 3: GEFILTERTE KUNDEN (joined)
-- Verknüpft Stammdaten mit prozessrelevanten Kunden (INNER JOIN)
-- Ergebnis: Nur Kunden, die auch in Prozessen verwendet werden
-- ----------------------------------------------------------------------------
joined AS (
    SELECT
        c.*
    FROM
        customer_contact_source c
        INNER JOIN process_source p ON c.COMPANY = p.COMPANY
        AND p.CUSTOMER_I_D = c.contact_customer_i_d
),

-- ----------------------------------------------------------------------------
-- CTE 4: DATENQUALITÄTSPRÜFUNGEN (checks)
-- Führt umfassende Validierungen für alle relevanten Felder durch
-- ----------------------------------------------------------------------------
checks AS (
    SELECT
        j.*,
        (
            -- ================================================================
            -- PRÜFUNG 1: ADDRESS_NAME (1-3) (Kontaktname)
            -- Validiert die kombinierten Namensfelder
            -- ================================================================
            CASE
                WHEN FULLNAME_T IS NULL OR FULLNAME_T = ''
                    THEN '|Kunde Bezeichnung 1-3 leer'
                WHEN ADDRESS_NAME != TRIM(ADDRESS_NAME)
                    AND ADDRESS_NAME2 != TRIM(ADDRESS_NAME2)
                    AND ADDRESS_NAME3 != TRIM(ADDRESS_NAME3)
                    THEN '' --'|Kunde Bezeichnung 1-3 mit Leerzeichen'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '' --'|Kunde Bezeichnung 1-3 keine Buchstaben'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '^[0-9\p{L}\s\-&\.,/()#:]+' FLAG 'i'
                    THEN '' --'|Kunde Bezeichnung 1-3 ungültig'
                WHEN FULLNAME_T LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Kunde Bezeichnung 1-3 obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 2: ADDRESS_STREET (Straßenname)
            -- Validiert Straßenname aus den Kontakten
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET) = '' OR ADDRESS_STREET IS NULL
                    THEN '|Strasse leer'
                WHEN ADDRESS_STREET != TRIM(ADDRESS_STREET)
                    THEN '' --'|Strasse mit Leerzeichen'
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '' --'|Strasse keine Buchstaben'
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$' FLAG 'i'
                    THEN '' --'|Strasse ungültig'
                WHEN ADDRESS_STREET LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Strasse obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 3: ADDRESS_STREET_NO (Hausnummer)
            -- Validiert Hausnummer aus den Kontakten
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET_NO) = '' OR ADDRESS_STREET_NO IS NULL
                    THEN '' --'|Hausnummer leer'
                WHEN ADDRESS_STREET_NO != TRIM(ADDRESS_STREET_NO)
                    THEN '' --'|Hausnummer mit Leerzeichen'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '[\p{N}]'
                    THEN '' --'|Hausnummer keine Zahlen'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '^\s*\p{N}+[\p{L}\s\-\/\.]*(\p{N}+)?[\p{L}]?$' FLAG 'i'
                    THEN '' --'|Hausnummer ungültig'
                WHEN ADDRESS_STREET_NO LIKE_REGEXPR 'n\.?a\.?' FLAG 'i'
                    THEN '' --'|Hausnummer obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 4: ADDRESS_Z_I_P_CODE (Postleitzahl)
            -- Validiert Postleitzahl mit länderspezifischen Mustern
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_Z_I_P_CODE) = '' OR ADDRESS_Z_I_P_CODE IS NULL
                    THEN '|PLZ leer'
                WHEN ADDRESS_Z_I_P_CODE != TRIM(ADDRESS_Z_I_P_CODE)
                    THEN '|PLZ mit Leerzeichen'
                WHEN ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '[\p{N}]'
                    THEN '|PLZ keine Zahlen'
                WHEN ADDRESS_COUNTRY = 'NL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}[\s]?[A-Za-z]{2}$'
                    THEN '|PLZ Muster <> NL'
                WHEN ADDRESS_COUNTRY = 'PL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{2}-?[\p{N}]{3}$'
                    THEN '|PLZ Muster <> PL'
                WHEN ADDRESS_COUNTRY = 'PT' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}-?[\p{N}]{3}$'
                    THEN '|PLZ Muster <> PT'
                WHEN ADDRESS_COUNTRY = 'GB' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z]{1,2}[\p{N}][A-Za-z0-9]?[\s]?[\p{N}][A-Za-z]{2}$'
                    THEN '|PLZ Muster <> GB'
                WHEN ADDRESS_COUNTRY = 'CA' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][\p{N}][A-Za-z][\s]?[\p{N}][A-Za-z][\p{N}]$'
                    THEN '|PLZ Muster <> CA'
                WHEN ADDRESS_COUNTRY = 'JP' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}-?[\p{N}]{4}$'
                    THEN '|PLZ Muster <> JP'
                WHEN ADDRESS_COUNTRY = 'TW' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}([\p{N}]{2})?$'
                    THEN '|PLZ Muster <> TW'
                WHEN ADDRESS_COUNTRY = 'BR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([\p{N}]{8}|[\p{N}]{5}-[\p{N}]{3})$'
                    THEN '|PLZ Muster <> BR'
                WHEN ADDRESS_COUNTRY = 'IE' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][0-9A-Za-z][0-9A-Za-z][\s]?[0-9A-Za-z]{4}$'
                    THEN '|PLZ Muster <> IE'
                WHEN ADDRESS_COUNTRY = 'AR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([A-Za-z][\p{N}]{4}[A-Za-z]{3}|[\p{N}]{4})$'
                    THEN '|PLZ Muster <> AR'
                WHEN ADDRESS_COUNTRY = 'CZ' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$'
                    THEN '|PLZ Muster <> CZ'
                WHEN ADDRESS_COUNTRY = 'SK' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$'
                    THEN '|PLZ Muster <> SK'
                WHEN ADDRESS_COUNTRY IN ('D', 'DE', 'ES', 'FR', 'IT', 'US', 'MX', 'MA', 'DZ',
                    'EG', 'GR', 'TR', 'UA', 'TH', 'MY', 'PH', 'PE', 'JO',
                    'SA', 'TN', 'MK', 'GT', 'HN', 'NI', 'SV', 'CR', 'PA',
                    'VE', 'GE', 'LT', 'LV')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{5}$'
                    THEN '|PLZ 5 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('AT', 'CH', 'DK', 'NO', 'SE', 'BE', 'LU', 'LI', 'IS',
                    'AU', 'BA', 'ME', 'MM', 'KH', 'LA', 'NP')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}$'
                    THEN '|PLZ 4 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('RU', 'CN', 'IN', 'KZ', 'KG', 'UZ', 'TJ', 'TM', 'VN',
                    'BY', 'SG', 'CO', 'CL')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{6}$'
                    THEN '|PLZ 6 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('IR')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{7}$'
                    THEN '|PLZ 7 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('IS')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}$'
                    THEN '|PLZ 3 Zahlen erwartet'
                WHEN ADDRESS_Z_I_P_CODE LIKE_REGEXPR '(00000|99999)'
                    THEN '|PLZ Testwert'
                WHEN TRIM(CONTACT_Z_I_P) = '' OR CONTACT_Z_I_P IS NULL
                    THEN '|PLZ (Kontakte) leer'
                WHEN CONTACT_Z_I_P != TRIM(CONTACT_Z_I_P)
                    THEN '|PLZ (Kontakte) mit Leerzeichen'
                WHEN CONTACT_Z_I_P NOT LIKE_REGEXPR '[\p{N}]'
                    THEN '|PLZ (Kontakte) keine Zahlen'
                WHEN ADDRESS_COUNTRY = 'NL' AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{4}[\s]?[A-Za-z]{2}$'
                    THEN '|PLZ (Kontakte) Muster <> NL'
                WHEN ADDRESS_COUNTRY = 'PL' AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{2}-?[\p{N}]{3}$'
                    THEN '|PLZ (Kontakte) Muster <> PL'
                WHEN ADDRESS_COUNTRY = 'PT' AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{4}-?[\p{N}]{3}$'
                    THEN '|PLZ (Kontakte) Muster <> PT'
                WHEN ADDRESS_COUNTRY IN ('D', 'DE', 'ES', 'FR', 'IT', 'US', 'MX', 'MA', 'DZ',
                    'EG', 'GR', 'TR', 'UA', 'TH', 'MY', 'PH', 'PE', 'JO',
                    'SA', 'TN', 'MK', 'GT', 'HN', 'NI', 'SV', 'CR', 'PA',
                    'VE', 'GE', 'LT', 'LV')
                    AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{5}$'
                    THEN '|PLZ (Kontakte) 5 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('AT', 'CH', 'DK', 'NO', 'SE', 'BE', 'LU', 'LI', 'IS',
                    'AU', 'BA', 'ME', 'MM', 'KH', 'LA', 'NP')
                    AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{4}$'
                    THEN '|PLZ (Kontakte) 4 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('RU', 'CN', 'IN', 'KZ', 'KG', 'UZ', 'TJ', 'TM', 'VN',
                    'BY', 'SG', 'CO', 'CL')
                    AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{6}$'
                    THEN '|PLZ (Kontakte) 6 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('IR')
                    AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{7}$'
                    THEN '|PLZ (Kontakte) 7 Zahlen erwartet'
                WHEN ADDRESS_COUNTRY IN ('IS')
                    AND TRIM(CONTACT_Z_I_P) <> ''
                    AND CONTACT_Z_I_P NOT LIKE_REGEXPR '^[\p{N}]{3}$'
                    THEN '|PLZ (Kontakte) 3 Zahlen erwartet'
                WHEN CONTACT_Z_I_P LIKE_REGEXPR '(00000|99999)'
                    THEN '|PLZ (Kontakte) Testwert'
                WHEN ADDRESS_Z_I_P_CODE != CONTACT_Z_I_P
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND TRIM(CONTACT_Z_I_P) <> ''
                    THEN '|PLZ-Inkonsistenz: PLZ (Adresse) <> CONTACT_Z_I_P'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 5: ADDRESS_CITY (Ort)
            -- Validiert Ortsname
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_CITY) = '' OR ADDRESS_CITY IS NULL
                    THEN '|Ort leer'
                WHEN ADDRESS_CITY != TRIM(ADDRESS_CITY)
                    THEN '' --'|Ort mit Leerzeichen'
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '' --'|Ort keine Buchstaben'
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$'
                    THEN '' --'|Ort ungültig'
                WHEN ADDRESS_CITY LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Ort obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 6: ADDRESS_COUNTRY (Land)
            -- Validiert Ländercode (ISO 3166-1 alpha-2)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_COUNTRY) = '' OR ADDRESS_COUNTRY IS NULL
                    THEN '|Land leer'
                WHEN ADDRESS_COUNTRY != TRIM(ADDRESS_COUNTRY)
                    THEN '' --'|Land mit Leerzeichen'
                WHEN ADDRESS_COUNTRY NOT LIKE_REGEXPR '^[A-Z]{2}$'
                    THEN '' --'|Land ungültig'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 7: ADDRESS_STATE (Bundesland)
            -- Validiert Bundesland-Code
            -- ================================================================
            CASE
                WHEN TRIM(address_state) = '' OR address_state IS NULL
                    THEN '' --'|Bundesland-Code leer'
                WHEN address_state != TRIM(address_state)
                    THEN '' --'|Bundesland-Code mit Leerzeichen'
                WHEN LENGTH(TRIM(address_state)) <> 3
                    THEN '' --'|Bundesland-Code nicht exakt 3 Zeichen'
                WHEN address_state NOT LIKE_REGEXPR '^[A-Za-z0-9]{3}$'
                    THEN '' --'|Bundesland-Code ungültig (nicht 3 Zeichen aus A-Z, a-z, 0-9)'
                WHEN address_state LIKE_REGEXPR '^[0-9]{3}$'
                    AND address_state IN ('000', '999')
                    THEN '' --'|Bundesland-Code: Nur Nullen oder Neunen (Testwert?)'
                WHEN address_state LIKE_REGEXPR '([[:<:]]|^)(TST|DEM|XXX|TMP|DEL|INV|TEST)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Bundesland-Code verdächtig (Test/System-Code)'
                WHEN address_state LIKE_REGEXPR '^[A-Za-z]{3}$'
                    AND address_state NOT LIKE_REGEXPR '^[A-Z]{3}$'
                    THEN '' --'|Bundesland-Code: Buchstaben sollten Großbuchstaben sein'
                WHEN LENGTH(REPLACE_REGEXPR('[0-9]' IN address_state WITH '')) = 0
                    AND address_state NOT LIKE_REGEXPR '(^[0-9]{3}$)'
                    THEN '' --'|Bundesland-Code: Gemischte Zahlen und Buchstaben'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 8: ADDRESS_E_MAIL (E-Mail)
            -- Validiert E-Mail-Adresse
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_E_MAIL) = '' OR ADDRESS_E_MAIL IS NULL
                    THEN '' --'|E-Mail leer'
                WHEN ADDRESS_E_MAIL != TRIM(ADDRESS_E_MAIL)
                    THEN '' --'|E-Mail mit Leerzeichen'
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '[\p{L}@]' FLAG 'i'
                    THEN '' --'|E-Mail keine Buchstaben oder @'
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '^[\p{L}\p{N}._%+-]+@[\p{L}\p{N}.-]+\.[\p{L}]{2,}$' FLAG 'i'
                    THEN '' --'|E-Mail ungültig'
                WHEN ADDRESS_E_MAIL LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|E-Mail obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 9: ADDRESS_TELEPHONE (Telefon)
            -- Validiert Telefonnummer
            -- ================================================================
            CASE
                WHEN TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)) = '' OR ADDRESS_TELEPHONE IS NULL
                    THEN '' --'|Telefon leer'
                WHEN ADDRESS_TELEPHONE != TRIM(ADDRESS_TELEPHONE)
                    THEN '' --'|Telefon mit Leerzeichen'
                WHEN ADDRESS_TELEPHONE NOT LIKE_REGEXPR '[\p{N}]'
                    THEN '' --'|Telefon keine Zahlen'
                WHEN ADDRESS_TELEPHONE NOT LIKE_REGEXPR '^\+?[1-9][0-9]{5,14}$'
                    THEN '' --'|Telefon ungültig'
                WHEN ADDRESS_TELEPHONE LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Telefon obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 10: ADDRESS_U_R_L (Website)
            -- Validiert Website-URL
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_U_R_L) = '' OR ADDRESS_U_R_L IS NULL
                    THEN '' --'|URL leer'
                WHEN ADDRESS_U_R_L != TRIM(ADDRESS_U_R_L)
                    THEN '' --'|URL mit leerzeichen'
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '' --'|URL keine Buchstaben'
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '^(https?://)?([a-zA-Z0-9-]+\.){1,}([a-zA-Z]{2,})(\/[^\s]*)?$'
                    THEN '' --'|URL ungültig'
                WHEN ADDRESS_U_R_L LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|URL obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 11: ADDRESS_SEARCH_TERM (Suchbegriff - Adresse)
            -- Validiert Adress-Suchbegriff
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_SEARCH_TERM) = '' OR ADDRESS_SEARCH_TERM IS NULL
                    THEN '' --'|Adresse Suchbegriff leer'
                WHEN ADDRESS_SEARCH_TERM != TRIM(ADDRESS_SEARCH_TERM)
                    THEN '' --'|Adresse Suchbegriff mit Leerzeichen'
                WHEN ADDRESS_SEARCH_TERM NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '' --'|Adresse Suchbegriff keine Buchstaben'
                WHEN ADDRESS_SEARCH_TERM NOT LIKE_REGEXPR '[0-9\p{L}\s-]' FLAG 'i'
                    THEN '' --'|Adresse Suchbegriff ungültig'
                WHEN ADDRESS_SEARCH_TERM LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Adresse Suchbegriff obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 12: CONTACT_CHANGE_DATE (Änderungsdatum)
            -- Validiert Änderungsdatum mit mehreren Datenqualitätsregeln
            -- ================================================================
            CASE
                WHEN contact_change_date IS NULL
                    THEN '' --'|Änderungsdatum leer'
                WHEN contact_change_date > CURRENT_DATE
                    THEN '' --'|Änderungsdatum in der Zukunft'
                WHEN contact_change_date < contact_creation_date
                    THEN '' --'|Änderungsdatum vor Erstellungsdatum'
                WHEN DAYS_BETWEEN(contact_change_date, CURRENT_DATE) > 3650
                    THEN '' --'|Änderungsdatum älter als 10 Jahre'
                WHEN DAYS_BETWEEN(contact_change_date, CURRENT_DATE) = 0
                    AND contact_change_user IS NULL
                    THEN '' --'|Heute geändert, aber keine Änderungsuser'
                WHEN YEAR(contact_change_date) < 2000
                    THEN '' --'|Änderungsdatum vor Jahr 2000 (Testwert?)'
                WHEN contact_change_date = contact_creation_date
                    AND contact_change_user != contact_creation_user
                    THEN '' --'|Änderungs- und Erstellungsdatum gleich, aber unterschiedliche Benutzer'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 13: CONTACT_CHANGE_USER (Änderungsbenutzer)
            -- Validiert Änderungsbenutzer mit mehreren Datenqualitätsregeln
            -- ================================================================
            CASE
                WHEN TRIM(contact_change_user) = '' OR contact_change_user IS NULL
                    THEN '' --'|Änderungsbenutzer leer'
                WHEN contact_change_user != TRIM(contact_change_user)
                    THEN '' --'|Änderungsbenutzer mit Leerzeichen'
                WHEN LENGTH(contact_change_user) > 255
                    THEN '' --'|Änderungsbenutzer zu lang (>255 Zeichen)'
                WHEN contact_change_user NOT LIKE_REGEXPR '^[\p{L}\p{N}._\-@]+$' FLAG 'i'
                    THEN '' --'|Änderungsbenutzer ungültig (Sonderzeichen)'
                WHEN contact_change_date IS NOT NULL
                    AND (contact_change_user IS NULL OR TRIM(contact_change_user) = '')
                    THEN '' --'|Änderungsdatum vorhanden, aber kein Änderungsbenutzer'
                WHEN contact_change_date > CURRENT_DATE
                    AND contact_change_user IS NOT NULL
                    THEN '' --'|Änderungsbenutzer bei Zukunftsdatum'
                WHEN contact_change_user LIKE_REGEXPR '([[:<:]]|^)(test|demo|admin|system|noreply|no-reply|null|undefined|unknown|administrator|guest|anonymous|invalid|obsolete|deprecated|inactive|disabled|deleted|archived|suspended|blocked|locked|temp|temporary|test_|_test|tmp_|_tmp)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Änderungsbenutzer verdächtig (Test/System-Account)'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 14: CONTACT_CREATION_DATE (Erstellungsdatum)
            -- Validiert Erstellungsdatum mit mehreren Datenqualitätsregeln
            -- ================================================================
            CASE
                WHEN contact_creation_date IS NULL
                    THEN '' --'|Erstellungsdatum leer'
                WHEN contact_creation_date > CURRENT_DATE
                    THEN '' --'|Erstellungsdatum in der Zukunft'
                WHEN contact_creation_date > contact_change_date
                    THEN '' --'|Erstellungsdatum nach Änderungsdatum'
                WHEN DAYS_BETWEEN(contact_creation_date, CURRENT_DATE) > 14600
                    THEN '' --'|Erstellungsdatum älter als 40 Jahre'
                WHEN YEAR(contact_creation_date) < 2000
                    THEN '' --'|Erstellungsdatum vor Jahr 2000 (Testwert?)'
                WHEN DAYS_BETWEEN(contact_creation_date, CURRENT_DATE) > 7300
                    AND DAYS_BETWEEN(contact_change_date, CURRENT_DATE) > 7300
                    THEN '' --'|Datensatz seit >20 Jahren nicht verändert'
                WHEN contact_creation_date = contact_change_date
                    AND contact_creation_user != contact_change_user
                    THEN '' --'|Erstellungs- und Änderungsdatum gleich, aber unterschiedliche Benutzer'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 15: CONTACT_CREATION_USER (Erstellungsbenutzer)
            -- Validiert Erstellungsbenutzer mit mehreren Datenqualitätsregeln
            -- ================================================================
            CASE
                WHEN TRIM(contact_creation_user) = '' OR contact_creation_user IS NULL
                    THEN '' --'|Erstellungsbenutzer leer'
                WHEN contact_creation_user != TRIM(contact_creation_user)
                    THEN '' --'|Erstellungsbenutzer mit Leerzeichen'
                WHEN LENGTH(contact_creation_user) > 255
                    THEN '' --'|Erstellungsbenutzer zu lang (>255 Zeichen)'
                WHEN contact_creation_user NOT LIKE_REGEXPR '^[\p{L}\p{N}._\-@]+$' FLAG 'i'
                    THEN '' --'|Erstellungsbenutzer ungültig (Sonderzeichen)'
                WHEN contact_creation_date IS NOT NULL
                    AND (contact_creation_user IS NULL OR TRIM(contact_creation_user) = '')
                    THEN '' --'|Erstellungsdatum vorhanden, aber kein Erstellungsbenutzer'
                WHEN contact_creation_date > CURRENT_DATE
                    AND contact_creation_user IS NOT NULL
                    THEN '' --'|Erstellungsbenutzer bei Zukunftsdatum'
                WHEN contact_creation_user LIKE_REGEXPR '([[:<:]]|^)(test|demo|admin|system|noreply|no-reply|null|undefined|unknown|administrator|guest|anonymous|invalid|obsolete|deprecated|inactive|disabled|deleted|archived|suspended|blocked|locked|temp|temporary|test_|_test|tmp_|_tmp|import|migration|batch|script|automation)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Erstellungsbenutzer verdächtig (Test/System-Account)'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 16: CONTACT_CREDIT_TERMS_DESC (Zahlungsbedingungen)
            -- Validiert Zahlungsbedingungen mit mehreren Datenqualitätsregeln
            -- ================================================================
            CASE
                WHEN TRIM(contact_credit_terms_desc) = '' OR contact_credit_terms_desc IS NULL
                    THEN '' --'|Zahlungsbedingungen leer'
                WHEN contact_credit_terms_desc != TRIM(contact_credit_terms_desc)
                    THEN '' --'|Zahlungsbedingungen mit führendem/abschließendem Leerzeichen'
                WHEN LENGTH(contact_credit_terms_desc) > 500
                    THEN '' --'|Zahlungsbedingungen zu lang (>500 Zeichen)'
                WHEN contact_credit_terms_desc LIKE_REGEXPR 'Bitte Text' FLAG 'i'
                    THEN '' --'|Zahlungsbedingungen: Platzhalter nicht ausgefüllt'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 17: CONTACT_INDUSTRY (Branche)
            -- Validiert Branchenkode (2-3 Ziffern oder 1 Buchstabe)
            -- ================================================================
            CASE
                WHEN TRIM(contact_industry) = '' OR contact_industry IS NULL
                    THEN '' --'|Branche leer'
                WHEN contact_industry != TRIM(contact_industry)
                    THEN '' --'|Branche mit Leerzeichen'
                WHEN LENGTH(contact_industry) > 10
                    THEN '' --'|Branche zu lang (>10 Zeichen)'
                WHEN NOT (contact_industry LIKE_REGEXPR '^[0-9]{2,3}$'
                    OR contact_industry LIKE_REGEXPR '^[A-Z]$' FLAG 'i')
                    THEN '' --'|Branche ungültig (nicht 2-3 Ziffern oder 1 Buchstabe)'
                WHEN contact_industry LIKE_REGEXPR '^0{2,3}$'
                    THEN '' --'|Branche Nur Nullen (Testwert?)'
                WHEN contact_industry LIKE_REGEXPR '^9{2,3}$'
                    THEN '' --'|Branche Nur Neunen (Testwert?)'
                WHEN contact_industry LIKE_REGEXPR '([[:<:]]|^)(test|demo|unknown|undefined|n\.?a\.?|xxx|temp)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Branche verdächtig (Test/Platzhalter)'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 18: CONTACT_NAME (Kontaktname)
            -- Validiert Kontaktname mit diakritischen Zeichen und Sonderzeichenerkennung
            -- ================================================================
            CASE
                WHEN TRIM(contact_name) = '' OR contact_name IS NULL
                    THEN '' --'|Kontaktname leer'
                WHEN contact_name != TRIM(contact_name)
                    THEN '' --'|Kontaktname mit führendem/abschließendem Leerzeichen'
                WHEN LENGTH(contact_name) > 255
                    THEN '' --'|Kontaktname zu lang (>255 Zeichen)'
                WHEN contact_name NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '' --'|Kontaktname keine Buchstaben'
                WHEN contact_name LIKE_REGEXPR '  +'
                    THEN '' --'|Kontaktname mit mehreren Leerzeichen hintereinander'
                WHEN contact_name LIKE_REGEXPR '[\#\$\%\&\*\^\~\`\|\\<>\{\}\[\]]+'
                    THEN '' --'|Kontaktname mit verdächtigen Sonderzeichen'
                WHEN contact_name LIKE_REGEXPR '^[0-9]+$'
                    THEN '' --'|Kontaktname nur Zahlen'
                WHEN contact_name LIKE_REGEXPR '([[:<:]]|^)(test|demo|unknown|undefined|n\.?a\.?|xxx|temp|temp|test_|_test|invalid|obsolete|deprecated)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Kontaktname verdächtig (Test/Platzhalter)'
                WHEN contact_name LIKE_REGEXPR '([[:<:]]|^)(bitte|please|ändern|change|edit|tbd|todo|wip|work in progress)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Kontaktname: Platzhalter/Anweisung'
                WHEN contact_name NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\-\.,''&/:()]+$' FLAG 'i'
                    THEN '' --'|Kontaktname enthält unerlaubte Zeichen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 19: CONTACT_PRICE_GROUP (Preisgruppe)
            -- Validiert Preisgruppe (exakt 3 Ziffern)
            -- ================================================================
            CASE
                WHEN TRIM(contact_price_group) = '' OR contact_price_group IS NULL
                    THEN '' --'|Preisgruppe leer'
                WHEN contact_price_group != TRIM(contact_price_group)
                    THEN '' --'|Preisgruppe mit Leerzeichen'
                WHEN LENGTH(TRIM(contact_price_group)) <> 3
                    THEN '' --'|Preisgruppe nicht exakt 3 Zeichen'
                WHEN contact_price_group NOT LIKE_REGEXPR '^[0-9]{3}$'
                    THEN '' --'|Preisgruppe ungültig (nicht 3 Ziffern)'
                WHEN contact_price_group = '000'
                    THEN '' --'|Preisgruppe: 000 (Testwert?)'
                WHEN contact_price_group = '999'
                    THEN '' --'|Preisgruppe: 999 (Testwert?)'
                WHEN contact_price_group LIKE_REGEXPR '111|222|333|444|555|666|777|888'
                    THEN '' --'|Preisgruppe: Nur gleiche Ziffern (verdächtig)'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 20: CONTACT_SEARCH_TERM (Suchbegriff Kontakt)
            -- Validiert Suchbegriff (ohne diakritische/Sonderzeichen)
            -- ================================================================
            CASE
                WHEN TRIM(contact_search_term) = '' OR contact_search_term IS NULL
                    THEN '' --'|Suchbegriff leer'
                WHEN contact_search_term != TRIM(contact_search_term)
                    THEN '' --'|Suchbegriff mit führendem/abschließendem Leerzeichen'
                WHEN LENGTH(contact_search_term) > 255
                    THEN '' --'|Suchbegriff zu lang (>255 Zeichen)'
                WHEN LENGTH(TRIM(contact_search_term)) < 2
                    THEN '' --'|Suchbegriff zu kurz (<2 Zeichen)'
                WHEN contact_search_term LIKE_REGEXPR '  +'
                    THEN '' --'|Suchbegriff mit mehreren Leerzeichen hintereinander'
                WHEN contact_search_term NOT LIKE_REGEXPR '^[A-Za-z0-9\s\-]+$'
                    THEN '' --'|Suchbegriff enthält unerlaubte Zeichen (nur A-Z, 0-9, Leerzeichen, Bindestrich erlaubt)'
                WHEN contact_search_term LIKE_REGEXPR '^[0-9\s\-]+$'
                    THEN '' --'|Suchbegriff nur Zahlen/Leerzeichen (keine Buchstaben)'
                WHEN contact_search_term LIKE_REGEXPR '([[:<:]]|^)(test|demo|unknown|undefined|n\.?a\.?|xxx|temp|invalid|sample|beispiel|muster)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Suchbegriff verdächtig (Test/Platzhalter)'
                WHEN contact_search_term LIKE_REGEXPR '([[:<:]]|^)(bitte|please|ändern|change|edit|tbd|todo|wip)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Suchbegriff: Anweisung statt Begriff'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 21: CONTACT_SELECTION (Selektion)
            -- Validiert Auswahl/Selektion mit Konsistenzprüfung zu contact_city
            -- ================================================================
            CASE
                WHEN TRIM(contact_selection) = '' OR contact_selection IS NULL
                    THEN '' --'|Selektion leer'
                WHEN contact_selection != TRIM(contact_selection)
                    THEN '' --'|Selektion mit führendem/abschließendem Leerzeichen'
                WHEN LENGTH(contact_selection) > 255
                    THEN '' --'|Selektion zu lang (>255 Zeichen)'
                WHEN contact_selection LIKE_REGEXPR '\s+'
                    THEN '' --'|Selektion mit mehreren Leerzeichen hintereinander'
                WHEN contact_selection NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\-\.,''&/:()]+$' FLAG 'i'
                    THEN '' --'|Selektion enthält unerlaubte Zeichen'
                WHEN contact_selection LIKE_REGEXPR '([[:<:]]|^)(test|demo|unknown|undefined|n\.?a\.?|xxx|temp|invalid|muster)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Selektion verdächtig (Test/Platzhalter)'
                WHEN UPPER(contact_selection) = UPPER(ADDRESS_CITY)
                    AND contact_selection != ADDRESS_CITY
                    THEN '' --'|Selektion und Ort unterscheiden sich nur in Groß-/Kleinschreibung'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 22: CONTACT_SPECIALIST (Sachbearbeiter)
            -- Validiert Sachbearbeiter-Code
            -- ================================================================
            CASE
                WHEN TRIM(contact_specialist) = '' OR contact_specialist IS NULL
                    THEN '' --'|Sachbearbeiter-Code leer'
                WHEN contact_specialist != TRIM(contact_specialist)
                    THEN '' --'|Sachbearbeiter-Code mit Leerzeichen'
                WHEN LENGTH(TRIM(contact_specialist)) <> 3
                    THEN '' --'|Sachbearbeiter-Code nicht exakt 3 Zeichen'
                WHEN contact_specialist NOT LIKE_REGEXPR '^[A-Z]{3}$'
                    THEN '' --'|Sachbearbeiter-Code ungültig (nicht 3 Großbuchstaben)'
                WHEN contact_specialist != UPPER(contact_specialist)
                    THEN '' --'|Sachbearbeiter-Code enthält Kleinbuchstaben oder Leerzeichen'
                WHEN contact_specialist LIKE_REGEXPR '^[AAA|EEE|III|OOO|UUU|ZZZ]+$'
                    THEN '' --'|Sachbearbeiter-Code: Nur gleiche Buchstaben (verdächtig)'
                WHEN contact_specialist LIKE_REGEXPR '([[:<:]]|^)(TST|DEM|XXX|TMP|DEL|INV|TEST|ADMIN)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Sachbearbeiter-Code verdächtig (Test/System-Code)'
                WHEN contact_specialist LIKE_REGEXPR '^[^A-Z]'
                    THEN '' --'|Sachbearbeiter-Code beginnt nicht mit Buchstaben'
                ELSE ''
            END
        ) AS DEFICIENCY_DESCRIPTION
    FROM
        joined j
)
SELECT
    -- Kommentieren Sie die folgende Zeile aus, um alles anzuzeigen
    TOP 25
    '05'                                                                    AS RULENUMBER,
    'Kontakte-Stammdaten Datenqualitätssicherung'                           AS RULENAME,
    DEFICIENCY_DESCRIPTION                                                  AS RULEDESCRIPTION,
    LENGTH(REPLACE_REGEXPR('[^\\|]' IN DEFICIENCY_DESCRIPTION WITH ''))     AS ERROREVALUATION,
    'VC_Interessent'                                                        AS AREA,
    'Interessent'                                                           AS RULEFIELD,
    REPLACE_REGEXPR('[\.]' IN CAST(contact_i_d AS NVARCHAR(256)) WITH '')   AS IDENTIFIER,
    FULLNAME_T                                                              AS DESCRIPTION,
    FULL_T                                                                  AS DESCRIPTION2,
    'Kontakt'                                                               AS CATEGORY,
    CURRENT_DATE                                                            AS ANALYSISDATE,
    COMPANY                                                                 AS COMPANY,
    'Kontakt'                                                               AS FIELDNAME,
    'paSystem'                                                              AS PERSON,
    CASE
        WHEN DEFICIENCY_DESCRIPTION <> '' THEN 'check'
        ELSE 'ok'
    END                                                                     AS STATUS
FROM
    checks
-- Kommentieren Sie die folgende Zeile aus, um alles anzuzeigen
WHERE DEFICIENCY_DESCRIPTION <> '' ORDER BY ERROREVALUATION DESC
