-- (DEFICIENCIES) Adressen
-- Generated: 12.03.2026 15:26:29
-- Prüfungen: 11
-- Regeln: 74 (aktiv: 53, inaktiv: 21)
-- 
--   Block 1: ADDRESS_NAME1-3 (Name - Adresse) (5 aktiv / 0 inaktiv)
--   Block 2: ADDRESS_STREET (Straßenname) (4 aktiv / 1 inaktiv)
--   Block 3: ADDRESS_STREET_NO (Hausnummer) (4 aktiv / 1 inaktiv)
--   Block 4: ADDRESS_SEARCH_TERM (Suchbegriff - Adresse) (0 aktiv / 5 inaktiv)
--   Block 5: ADDRESS_Z_I_P_CODE (Postleitzahl) (20 aktiv / 1 inaktiv)
--   Block 6: ADDRESS_CITY (Ort) (5 aktiv / 0 inaktiv)
--   Block 7: ADDRESS_COUNTRY (Land) (4 aktiv / 1 inaktiv)
--   Block 8: ADDRESS_STATE (Bundesland) (0 aktiv / 8 inaktiv)
--   Block 9: ADDRESS_E_MAIL (E-Mail) (4 aktiv / 1 inaktiv)
--   Block 10: ADDRESS_TELEPHONE (Telefonnummer) (3 aktiv / 2 inaktiv)
--   Block 11: ADDRESS_U_R_L (Website) (4 aktiv / 1 inaktiv)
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
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'ADDRESS'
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
            -- PRÜFUNG 1: ADDRESS_NAME1-3 (Name - Adresse)
            -- Validiert die kombinierten Namensfelder des Kundennamen aus der S_Adresse
            -- ================================================================
            CASE
                WHEN FULLNAME_T IS NULL OR FULLNAME_T = ''
                    THEN '|NAME 1-3 leer'
                WHEN ADDRESS_NAME != TRIM(ADDRESS_NAME)
                    AND ADDRESS_NAME2 != TRIM(ADDRESS_NAME2)
                    AND ADDRESS_NAME3 != TRIM(ADDRESS_NAME3)
                    THEN '|NAME 1-3 mit Leerzeichen'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i'
                    THEN '|NAME 1-3 keine Buchstaben'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '^[0-9\p{L}\s\-&\.,/()#:]+' FLAG 'i'
                    THEN '|NAME 1-3 ungültig'
                WHEN FULLNAME_T LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|NAME 1-3 obsolete'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 2: ADDRESS_STREET (Straßenname)
            -- Validiert Straßenname aus der Adresse des Kunden
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET) = '' OR ADDRESS_STREET IS NULL
                    THEN '' --'|Strasse leer'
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
                    THEN '' --'|PLZ leer'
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
            -- Validiert Ländercode
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_COUNTRY) = '' OR ADDRESS_COUNTRY IS NULL
                    THEN '|Land leer'
                WHEN ADDRESS_COUNTRY != TRIM(ADDRESS_COUNTRY)
                    THEN '|Land mit Leerzeichen'
                WHEN TRIM(ADDRESS_COUNTRY) NOT LIKE_REGEXPR '^[A-Za-z]{2,3}$'
                    THEN '|Land keine Buchstaben'
                WHEN ADDRESS_COUNTRY NOT LIKE_REGEXPR '^[A-Z]{2}$'
                    THEN '' --'|Land ungültig einfach'
                WHEN UPPER(TRIM(ADDRESS_COUNTRY)) NOT IN (
                                        'AD', 'AE', 'AF', 'AG', 'AI', 'AL', 'AM', 'AO', 'AQ', 'AR', 'AS', 'AT', 'AU', 'AW', 'AX', 'AZ',
                                        'BA', 'BB', 'BD', 'BE', 'BF', 'BG', 'BH', 'BI', 'BJ', 'BL', 'BM', 'BN', 'BO', 'BQ', 'BR', 'BS',
                                        'BT', 'BV', 'BW', 'BY', 'BZ',
                                        'CA', 'CC', 'CD', 'CF', 'CG', 'CH', 'CI', 'CK', 'CL', 'CM', 'CN', 'CO', 'CR', 'CU', 'CV', 'CW', 'CX', 'CY', 'CZ',
                                        'DE', 'DJ', 'DK', 'DM', 'DO', 'DZ',
                                        'EC', 'EE', 'EG', 'EH', 'ER', 'ES', 'ET',
                                        'FI', 'FJ', 'FK', 'FM', 'FO', 'FR',
                                        'GA', 'GB', 'GD', 'GE', 'GF', 'GG', 'GH', 'GI', 'GL', 'GM', 'GN', 'GP', 'GQ', 'GR', 'GS', 'GT', 'GU', 'GW', 'GY',
                                        'HK', 'HM', 'HN', 'HR', 'HT', 'HU',
                                        'ID', 'IE', 'IL', 'IM', 'IN', 'IO', 'IQ', 'IR', 'IS', 'IT',
                                        'JE', 'JM', 'JO', 'JP',
                                        'KE', 'KG', 'KH', 'KI', 'KM', 'KN', 'KP', 'KR', 'KW', 'KY', 'KZ',
                                        'LA', 'LB', 'LC', 'LI', 'LK', 'LR', 'LS', 'LT', 'LU', 'LV', 'LY',
                                        'MA', 'MC', 'MD', 'ME', 'MF', 'MG', 'MH', 'MK', 'ML', 'MM', 'MN', 'MO', 'MP', 'MQ', 'MR', 'MS', 'MT', 'MU', 'MV', 'MW', 'MX', 'MY', 'MZ',
                                        'NA', 'NC', 'NE', 'NF', 'NG', 'NI', 'NL', 'NO', 'NP', 'NR', 'NU', 'NZ',
                                        'OM',
                                        'PA', 'PE', 'PF', 'PG', 'PH', 'PK', 'PL', 'PM', 'PN', 'PR', 'PS', 'PT', 'PW', 'PY',
                                        'QA',
                                        'RE', 'RO', 'RS', 'RU', 'RW',
                                        'SA', 'SB', 'SC', 'SD', 'SE', 'SG', 'SH', 'SI', 'SJ', 'SK', 'SL', 'SM', 'SN', 'SO', 'SR', 'SS', 'ST', 'SV', 'SX', 'SY', 'SZ',
                                        'TC', 'TD', 'TF', 'TG', 'TH', 'TJ', 'TK', 'TL', 'TM', 'TN', 'TO', 'TR', 'TT', 'TV', 'TW', 'TZ',
                                        'UA', 'UG', 'UM', 'US', 'UY', 'UZ',
                                        'VA', 'VC', 'VE', 'VG', 'VI', 'VN', 'VU',
                                        'WF', 'WS',
                                        'YE', 'YT',
                                        'ZA', 'ZM', 'ZW',
                                        'DEU', 'FRA', 'ITA', 'ESP', 'GBR', 'USA', 'CHE', 'AUT', 'NLD', 'BEL', 'NOR', 'SWE', 'DNK', 'POL', 'RUS', 'CHN', 'JPN', 'IND', 'CAN', 'AUS', 'ZAF', 'BRA', 'MEX'
                                    )
                    THEN '|Land ungültig (ISO 3166-1 alpha-2)'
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
                    THEN '|E-Mail ungültig'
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
            END
        ) AS DEFICIENCY_DESCRIPTION
    FROM
        customer_source j
)

-- ----------------------------------------------------------------------------
-- HAUPTABFRAGE: TOP 25 KUNDEN MIT DEN MEISTEN MÄNGELN
-- Formatiert die Ergebnisse für das DQM-Reporting
-- ----------------------------------------------------------------------------
SELECT
    TOP 25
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
WHERE DEFICIENCY_DESCRIPTION <> '' ORDER BY ERROREVALUATION DESC
