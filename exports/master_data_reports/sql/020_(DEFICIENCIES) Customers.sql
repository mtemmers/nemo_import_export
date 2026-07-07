-- (DEFICIENCIES) Kunden
-- Generated: 16.03.2026 14:34:24
-- Prüfungen: 20
-- Regeln: 105 (aktiv: 69, inaktiv: 36)
-- 
--   Block 1: ADDRESS_NAME1-3 (Kundenname) (5 aktiv / 0 inaktiv)
--   Block 2: ADDRESS_STREET (Straßenname) (5 aktiv / 0 inaktiv)
--   Block 3: ADDRESS_STREET_NO (Hausnummer) (4 aktiv / 1 inaktiv)
--   Block 4: ADDRESS_SEARCH_TERM (Suchbegriff - Adresse) (0 aktiv / 5 inaktiv)
--   Block 5: ADDRESS_Z_I_P_CODE (Postleitzahl) (21 aktiv / 0 inaktiv)
--   Block 6: ADDRESS_CITY (Ort) (5 aktiv / 0 inaktiv)
--   Block 7: ADDRESS_COUNTRY (Land) (2 aktiv / 1 inaktiv)
--   Block 8: ADDRESS_STATE (Bundesland) (0 aktiv / 8 inaktiv)
--   Block 9: ADDRESS_E_MAIL (E-Mail) (3 aktiv / 2 inaktiv)
--   Block 10: ADDRESS_TELEPHONE (Telefonnummer) (3 aktiv / 2 inaktiv)
--   Block 11: ADDRESS_U_R_L (Website) (4 aktiv / 1 inaktiv)
--   Block 12: CUSTOMER_SEARCH_TERM (Suchbegriff - Kunde) (4 aktiv / 1 inaktiv)
--   Block 13: CUSTOMER_INDUSTRY (Branche) (0 aktiv / 3 inaktiv)
--   Block 14: CUSTOMER_CREDIT_TERMS_DESC (Zahlungsbedingungen) (0 aktiv / 2 inaktiv)
--   Block 15: CUSTOMER_PAYMENT_METHOD (Zahlungsmethode) (0 aktiv / 2 inaktiv)
--   Block 16: CUSTOMER_PRICE_GROUP (Preisgruppe) (0 aktiv / 2 inaktiv)
--   Block 17: CUSTOMER_CREATION_DATE (Erstellungsdatum) (4 aktiv / 0 inaktiv)
--   Block 18: CUSTOMER_CHANGE_DATE (Änderungsdatum) (5 aktiv / 0 inaktiv)
--   Block 19: CUSTOMER_CREATION_USER (Erstellungsbenutzer) (2 aktiv / 3 inaktiv)
--   Block 20: CUSTOMER_CHANGE_USER (Änderungsbenutzer) (2 aktiv / 3 inaktiv)
WITH customer_source AS (
    SELECT
        company,					    -- #ERP-Origin: S_Firma.Firma
        MASTER_DATA_SUB_TYPE,           -- #Typ der Stammdaten (z.B. 'CUSTOMER' für Kunden)
        address_i_d,				    -- #ERP-Origin: S_Adresse.AdressNr
        customer_i_d,				    -- #ERP-Origin: S_Kunde.Kunde
        address_city,				    -- #ERP-Origin: S_Adresse.Ort
        address_country,			    -- #ERP-Origin: S_Adresse.Staat
        address_e_mail,				    -- #ERP-Origin: S_Adresse.EMail
        address_name,				    -- #ERP-Origin: S_Adresse.Name1
        address_name2,				    -- #ERP-Origin: S_Adresse.Name2
        address_name3,				    -- #ERP-Origin: S_Adresse.Name3
        address_search_term,		    -- #ERP-Origin: S_Adresse.Suchbegriff
        address_street,				    -- #ERP-Origin: S_Adresse.Strasse
        address_street_no,			    -- #ERP-Origin: S_Adresse.Hausnummer
        address_state,					-- #ERP-Origin: S_Adresse.Bundesland
        address_telephone,			    -- #ERP-Origin: S_Adresse.Telefon
        address_u_r_l,				    -- #ERP-Origin: S_Adresse.HomePage
        address_z_i_p_code,			    -- #ERP-Origin: S_Adresse.PLZ
        customer_change_date,		    -- #ERP-Origin: S_Kunde.AenderungDatum
        customer_change_user,		    -- #ERP-Origin: S_Kunde.AenderungBenutzer
        customer_creation_date,		    -- #ERP-Origin: S_Kunde.AnlageDatum
        customer_creation_user,		    -- #ERP-Origin: S_Kunde.AnlageBenutzer
        customer_credit_terms_desc,	    -- #ERP-Origin: S_ZahlZielSpr.Bezeichnung
        customer_industry,			    -- #ERP-Origin: S_Kunde.Branche
        customer_payment_method,	    -- #ERP-Origin: S_Kunde.ZahlungsArt
        customer_price_group,		    -- #ERP-Origin: S_Kunde.PreisGruppe
        customer_search_term,		    -- #ERP-Origin: S_Kunde.Suchbegriff
        -- Hilfsspalte: Vollständiger Name (NAME1 + NAME2 + NAME3)
        -- Mehrfache Leerzeichen werden durch einzelnes Leerzeichen ersetzt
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
                '|<Kunde Suchbegriff>' || CUSTOMER_SEARCH_TERM || 
                '|<Kunde Bez 1>' || ADDRESS_NAME || 
                '|<Kunde Bez 2>' || ADDRESS_NAME2 || 
                '|<Kunde Bez 3>' || ADDRESS_NAME3 || 
                '|<Strasse>' || ADDRESS_STREET || 
                '|<Hausnummer>' || ADDRESS_STREET_NO || 
                '|<PLZ>' || ADDRESS_Z_I_P_CODE || 
                '|<Ort>' || ADDRESS_CITY || 
                '|<Land>' || ADDRESS_COUNTRY || 
                '|<Telefon>' || ADDRESS_TELEPHONE || 
                '|<E-Mail>' || ADDRESS_E_MAIL || 
                '|<Adresse Suchbegriff>' || ADDRESS_SEARCH_TERM || 
                '|<URL>' || ADDRESS_U_R_L || 
                '|<Branche>' || CUSTOMER_INDUSTRY || 
                '|<S_ZahlZielSpr.Bezeichnung>' || CUSTOMER_CREDIT_TERMS_DESC || 
                '|<S_Kunde.ZahlungsArt>' || CUSTOMER_PAYMENT_METHOD || 
                '|<S_Kunde.PreisGruppe>' || CUSTOMER_PRICE_GROUP
            ) WITH ' '
        ) AS FULL_T
    FROM
        $schema.$table
    WHERE
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'CUSTOMER'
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
        customer_source c
        INNER JOIN process_source p ON c.COMPANY = p.COMPANY
        AND c.CUSTOMER_I_D = p.CUSTOMER_I_D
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
            -- PRÜFUNG 1: ADDRESS_NAME1-3 (Kundenname)
            -- Validiert die kombinierten Namensfelder des Kundennamen aus der S_Adresse
            -- ================================================================
            CASE
                WHEN FULLNAME_T IS NULL OR FULLNAME_T = ''
                    THEN '|Kunde Bezeichnung 1-3 leer'
                WHEN ADDRESS_NAME != TRIM(ADDRESS_NAME)
                    AND ADDRESS_NAME2 != TRIM(ADDRESS_NAME2)
                    AND ADDRESS_NAME3 != TRIM(ADDRESS_NAME3)
                    THEN '|Kunde Bezeichnung 1-3 mit Leerzeichen'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '|Kunde Bezeichnung 1-3 keine Buchstaben'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '^[0-9\p{L}\s\-&\.,/()#:]+' FLAG 'i'
                    THEN '|Kunde Bezeichnung 1-3 ungültig'
                WHEN FULLNAME_T LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Kunde Bezeichnung 1-3 obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 2: ADDRESS_STREET (Straßenname)
            -- Validiert Straßenname aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET) = '' OR ADDRESS_STREET IS NULL
                    THEN '|Strasse leer'
                WHEN ADDRESS_STREET != TRIM(ADDRESS_STREET)
                    THEN '|Strasse mit Leerzeichen'
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '|Strasse keine Buchstaben'
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$' FLAG 'i'
                    THEN '|Strasse ungültig'
                WHEN ADDRESS_STREET LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Strasse obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 3: ADDRESS_STREET_NO (Hausnummer)
            -- Validiert Hausnummer aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET_NO) = '' OR ADDRESS_STREET_NO IS NULL
                    THEN '' --'|Hausnummer leer'
                WHEN ADDRESS_STREET_NO != TRIM(ADDRESS_STREET_NO)
                    THEN '|Hausnummer mit Leerzeichen'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '[\p{N}]'
                    THEN '|Hausnummer keine Zahlen'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '^\s*\p{N}+[\p{L}\s\-\/\.]*(\p{N}+)?[\p{L}]?$' FLAG 'i'
                    THEN '|Hausnummer ungültig'
                WHEN ADDRESS_STREET_NO LIKE_REGEXPR 'n\.?a\.?' FLAG 'i'
                    THEN '|Hausnummer obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 4: ADDRESS_SEARCH_TERM (Suchbegriff - Adresse)
            -- Validiert Suchbegriff aus der Adresse des Kunden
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
            -- PRÜFUNG 5: ADDRESS_Z_I_P_CODE (Postleitzahl)
            -- Validiert Postleitzahl mit länderspezifischen Mustern aus der Adresse des Kunden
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
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 6: ADDRESS_CITY (Ort)
            -- Validiert Ortsname aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_CITY) = '' OR ADDRESS_CITY IS NULL
                    THEN '|Ort leer'
                WHEN ADDRESS_CITY != TRIM(ADDRESS_CITY)
                    THEN '|Ort mit Leerzeichen'
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '|Ort keine Buchstaben'
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$'
                    THEN '|Ort ungültig'
                WHEN ADDRESS_CITY LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Ort obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 7: ADDRESS_COUNTRY (Land)
            -- Validiert Ländercode (ISO 3166-1 alpha-2) aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_COUNTRY) = '' OR ADDRESS_COUNTRY IS NULL
                    THEN '|Land leer'
                WHEN ADDRESS_COUNTRY != TRIM(ADDRESS_COUNTRY)
                    THEN '|Land mit Leerzeichen'
                WHEN ADDRESS_COUNTRY NOT LIKE_REGEXPR '^[A-Z]{2}$'
                    THEN '' --'|Land ungültig'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 8: ADDRESS_STATE (Bundesland)
            -- Validiert Bundesland-Code des Kunden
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
            -- PRÜFUNG 9: ADDRESS_E_MAIL (E-Mail)
            -- Validiert E-Mail-Adresse aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_E_MAIL) = '' OR ADDRESS_E_MAIL IS NULL
                    THEN '' --'|E-Mail leer'
                WHEN ADDRESS_E_MAIL != TRIM(ADDRESS_E_MAIL)
                    THEN '|E-Mail mit Leerzeichen'
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '[\p{L}@]' FLAG 'i'
                    THEN '|E-Mail keine Buchstaben oder @'
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '^[\p{L}\p{N}._%+-]+@[\p{L}\p{N}.-]+\.[\p{L}]{2,}$' FLAG 'i'
                    THEN '' --'|E-Mail ungültig'
                WHEN ADDRESS_E_MAIL LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|E-Mail obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 10: ADDRESS_TELEPHONE (Telefonnummer)
            -- Validiert Telefonnummer aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)) = '' OR ADDRESS_TELEPHONE IS NULL
                    THEN '' --'|Telefon leer'
                WHEN ADDRESS_TELEPHONE != TRIM(ADDRESS_TELEPHONE)
                    THEN '|Telefon mit Leerzeichen'
                WHEN ADDRESS_TELEPHONE NOT LIKE_REGEXPR '[\p{N}]'
                    THEN '|Telefon keine Zahlen'
                WHEN ADDRESS_TELEPHONE NOT LIKE_REGEXPR '^\+?[1-9][0-9]{5,14}$'
                    THEN '' --'|Telefon ungültig'
                WHEN ADDRESS_TELEPHONE LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Telefon obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 11: ADDRESS_U_R_L (Website)
            -- Validiert Website-URL aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_U_R_L) = '' OR ADDRESS_U_R_L IS NULL
                    THEN '' --'|URL leer'
                WHEN ADDRESS_U_R_L != TRIM(ADDRESS_U_R_L)
                    THEN '|URL mit leerzeichen'
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '|URL keine Buchstaben'
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '^(https?://)?([a-zA-Z0-9-]+\.){1,}([a-zA-Z]{2,})(\/[^\s]*)?$'
                    THEN '|URL ungültig'
                WHEN ADDRESS_U_R_L LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|URL obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 12: CUSTOMER_SEARCH_TERM (Suchbegriff - Kunde)
            -- Validiert Kunden-Suchbegriff
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_SEARCH_TERM) = '' OR CUSTOMER_SEARCH_TERM IS NULL
                    THEN '' --'|Kunde Suchbegriff leer'
                WHEN CUSTOMER_SEARCH_TERM != TRIM(CUSTOMER_SEARCH_TERM)
                    THEN '|Kunde Suchbegriff mit Leerzeichen'
                WHEN CUSTOMER_SEARCH_TERM NOT LIKE_REGEXPR '[\p{L}\p{N}]' FLAG 'i'
                    THEN '|Kunde Suchbegriff keine Buchstaben oder Zahlen'
                WHEN CUSTOMER_SEARCH_TERM NOT LIKE_REGEXPR '[0-9\p{L}\s-]' FLAG 'i'
                    THEN '|Kunde Suchbegriff ungültig'
                WHEN CUSTOMER_SEARCH_TERM LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Kunde Suchbegriff obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 13: CUSTOMER_INDUSTRY (Branche)
            -- Validiert Branchenschlüssel aus dem Kunden
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_INDUSTRY) = '' OR CUSTOMER_INDUSTRY IS NULL
                    THEN '' --'|Branche leer'
                WHEN CUSTOMER_INDUSTRY != TRIM(CUSTOMER_INDUSTRY)
                    THEN '' --'|Branche mit Leerzeichen'
                WHEN CUSTOMER_INDUSTRY NOT LIKE_REGEXPR '[\p{N}]' FLAG 'i'
                    THEN '' --'|Branche keine Zahlen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 14: CUSTOMER_CREDIT_TERMS_DESC (Zahlungsbedingungen)
            -- Validiert Zahlungsbedingungen des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_CREDIT_TERMS_DESC) = '' OR CUSTOMER_CREDIT_TERMS_DESC IS NULL
                    THEN '' --'|ZahlungsZiel leer'
                WHEN CUSTOMER_CREDIT_TERMS_DESC != TRIM(CUSTOMER_CREDIT_TERMS_DESC)
                    THEN '' --'|ZahlungsZiel mit Leerzeichen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 15: CUSTOMER_PAYMENT_METHOD (Zahlungsmethode)
            -- Validiert Zahlungsmethode aus dem Kunden
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_PAYMENT_METHOD) = '' OR CUSTOMER_PAYMENT_METHOD IS NULL
                    THEN '' --'|Zahlungsart leer'
                WHEN CUSTOMER_PAYMENT_METHOD != TRIM(CUSTOMER_PAYMENT_METHOD)
                    THEN '' --'|Zahlungsart mit Leerzeichen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 16: CUSTOMER_PRICE_GROUP (Preisgruppe)
            -- Validiert Preisgruppe des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_PRICE_GROUP) = '' OR CUSTOMER_PRICE_GROUP IS NULL
                    THEN '' --'|Preisgruppe leer'
                WHEN CUSTOMER_PRICE_GROUP != TRIM(CUSTOMER_PRICE_GROUP)
                    THEN '' --'|Preisgruppe mit Leerzeichen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 17: CUSTOMER_CREATION_DATE (Erstellungsdatum)
            -- Validiert Erstellungsdatum des Kunden
            -- ================================================================
            CASE
                WHEN CUSTOMER_CREATION_DATE IS NULL
                    THEN '|Anlagedatum leer'
                WHEN CUSTOMER_CREATION_DATE > CURRENT_DATE
                    THEN '|Anlagedatum in Zukunft'
                WHEN DAYS_BETWEEN(CUSTOMER_CREATION_DATE, CURRENT_DATE) / 365 > 100
                    THEN '|Anlagedatum zu alt'
                WHEN CUSTOMER_CREATION_DATE < CAST('1900-01-01' AS DATE)
                    THEN '|Anlagedatum vor 1900'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 18: CUSTOMER_CHANGE_DATE (Änderungsdatum)
            -- Validiert Änderungsdatum des Kunden
            -- ================================================================
            CASE
                WHEN CUSTOMER_CHANGE_DATE IS NULL
                    THEN '|Aenderungsdatum leer'
                WHEN CUSTOMER_CHANGE_DATE > CURRENT_DATE
                    THEN '|Aenderungsdatum in Zukunft'
                WHEN CUSTOMER_CHANGE_DATE < CUSTOMER_CREATION_DATE
                    THEN '|Aenderungsdatum vor Anlagedatum'
                WHEN DAYS_BETWEEN(CUSTOMER_CHANGE_DATE, CURRENT_DATE) / 365 > 100
                    THEN '|Aenderungsdatum zu alt'
                WHEN CUSTOMER_CHANGE_DATE < CAST('1900-01-01' AS DATE)
                    THEN '|Aenderungsdatum vor 1900'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 19: CUSTOMER_CREATION_USER (Erstellungsbenutzer)
            -- Validiert Erstellungsbenutzer des Kunden
            -- ================================================================
            CASE
                WHEN CUSTOMER_CREATION_DATE IS NOT NULL
                    AND (CUSTOMER_CREATION_USER IS NULL OR TRIM(CUSTOMER_CREATION_USER) = '')
                    THEN '|Anlagebenutzer leer'
                WHEN CUSTOMER_CREATION_USER != TRIM(CUSTOMER_CREATION_USER)
                    THEN '|Anlagebenutzer mit Leerzeichen'
                WHEN CUSTOMER_CREATION_USER IS NOT NULL
                    AND LENGTH(TRIM(CUSTOMER_CREATION_USER)) < 3
                    THEN '' --'|Anlagebenutzer zu kurz'
                WHEN CUSTOMER_CREATION_USER IS NOT NULL
                    AND CUSTOMER_CREATION_USER NOT LIKE_REGEXPR '^[A-Za-z0-9_.]+$'
                    THEN '' --'|Anlagebenutzer ungültige Zeichen'
                WHEN CUSTOMER_CREATION_USER LIKE_REGEXPR '([[:<:]]|^)(test|demo|admin|system|guest|default|invalid)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Anlagebenutzer Testkonto'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 20: CUSTOMER_CHANGE_USER (Änderungsbenutzer)
            -- Validiert Änderungsbenutzer des Kunden
            -- ================================================================
            CASE
                WHEN CUSTOMER_CHANGE_DATE IS NOT NULL
                    AND (CUSTOMER_CHANGE_USER IS NULL OR TRIM(CUSTOMER_CHANGE_USER) = '')
                    THEN '|Aenderungsbenutzer leer'
                WHEN CUSTOMER_CHANGE_USER != TRIM(CUSTOMER_CHANGE_USER)
                    THEN '|Aenderungsbenutzer mit Leerzeichen'
                WHEN CUSTOMER_CHANGE_USER IS NOT NULL
                    AND LENGTH(TRIM(CUSTOMER_CHANGE_USER)) < 3
                    THEN '' --'|Aenderungsbenutzer zu kurz'
                WHEN CUSTOMER_CHANGE_USER IS NOT NULL
                    AND CUSTOMER_CHANGE_USER NOT LIKE_REGEXPR '^[A-Za-z0-9_.]+$'
                    THEN '' --'|Aenderungsbenutzer ungültige Zeichen'
                WHEN CUSTOMER_CHANGE_USER LIKE_REGEXPR '([[:<:]]|^)(test|demo|guest|default|invalid)([[:>:]]|$)' FLAG 'i'
                    THEN '' --'|Aenderungsbenutzer Testkonto'
                ELSE ''
            END
        ) AS DEFICIENCY_DESCRIPTION
    FROM
        joined j
)

-- ----------------------------------------------------------------------------
-- HAUPTABFRAGE: TOP 25 KUNDEN MIT DEN MEISTEN MÄNGELN
-- Formatiert die Ergebnisse für das DQM-Reporting
-- ----------------------------------------------------------------------------
SELECT
    -- Auskommentieren, wenn alle Kunden ausgegeben werden sollen für Monitoring in Nemo
    -- TOP 25
    '01'                                                                AS RULENUMBER,
    'Kunden-Stammdaten Datenqualitätssicherung'                         AS RULENAME,
    DEFICIENCY_DESCRIPTION                                              AS RULEDESCRIPTION,
    LENGTH(REPLACE_REGEXPR('[^|]' IN DEFICIENCY_DESCRIPTION WITH ''))   AS ERROREVALUATION,
    'S_Kunde'                                                           AS AREA,
    'Kunde'                                                             AS RULEFIELD,
    REPLACE_REGEXPR('\.' IN CUSTOMER_I_D WITH '')                       AS IDENTIFIER,
    FULLNAME_T                                                          AS DESCRIPTION,
    FULL_T                                                              AS DESCRIPTION2,
    'Kunde'                                                             AS CATEGORY,
    CURRENT_DATE                                                        AS ANALYSISDATE,
    COMPANY                                                             AS COMPANY,
    'Kunde'                                                             AS FIELDNAME,
    'paSystem'                                                          AS PERSON,
    (CASE
            WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check' ELSE 'ok'
            END
    )                                                                   AS STATUS
FROM
    checks
    -- Auskommentieren, wenn nur die Kunden mit Mängeln ausgegeben werden sollen
    -- WHERE DEFICIENCY_DESCRIPTION <> '' ORDER BY ERROREVALUATION DESC
