-- ============================================================================
-- SUPPLIER RELEVANCY paDQM - DATA QUALITY MONITORING
-- ============================================================================
-- Zweck: Identifiziert die 25 Lieferanten mit den meisten Datenqualitätsmängeln,
--        die aktiv in Geschäftsprozessen verwendet werden
--
-- Ablauf:
-- 1. supp_src:  Lädt Lieferanten-Quelldaten und bereitet Vollnamen auf
-- 2. proc_src:  Filtert in paDQM verarbeitete Lieferanten aus pa_export
-- 3. joined:    INNER JOIN: Nur relevante Lieferanten in Prozessen
-- 4. checks:    Führt 16 umfassende Datenqualitätsprüfungen durch
-- 5. Final:     Gibt Top 25 Datensätze mit Mängeln aus, sortiert nach Schweregrad
-- ============================================================================
-- CTE 1: LIEFERANTEN-STAMMDATEN (supp_src)
-- Lädt alle relevanten Lieferantenfelder und erstellt Volltext-Konkatenationen
-- ============================================================================
WITH supp_src AS (
    SELECT
        -- Primärschlüssel
        ADDRESS_I_D,
        SUPPLIER_I_D,
        MASTER_DATA_SUB_TYPE,
        COMPANY,
        
        -- Adressdaten
        ADDRESS_NAME,
        ADDRESS_NAME2,
        ADDRESS_NAME3,
        ADDRESS_STREET,
        ADDRESS_STREET_NO,
        ADDRESS_Z_I_P_CODE,
        ADDRESS_CITY,
        ADDRESS_COUNTRY,
        
        -- Kontaktdaten
        ADDRESS_TELEPHONE,
        ADDRESS_E_MAIL,
        ADDRESS_U_R_L,
        
        -- Suchdaten und Zusatzinformationen
        ADDRESS_SEARCH_TERM,
        SUPPLIER_SEARCH_TERM,
        SUPPLIER_INDUSTRY,
        SUPPLIER_CREDIT_TERMS_DESC,
        SUPPLIER_PAYMENT_METHOD,
        
        -- Änderungs-/Erstellungsdaten
        SUPPLIER_CHANGE_DATE,
        SUPPLIER_CHANGE_USER,
        SUPPLIER_CREATION_DATE,
        SUPPLIER_CREATION_USER,
        
        -- Bereinigter Vollname (NAME1 + NAME2 + NAME3)
        -- Entfernt mehrfache Leerzeichen
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                COALESCE(ADDRESS_NAME, '') || ' ' || 
                COALESCE(ADDRESS_NAME2, '') || ' ' || 
                COALESCE(ADDRESS_NAME3, '')
            ) WITH ' '
        ) AS FULLNAME_T,
        
        -- Vollständiger Datensatz als strukturierter Text
        -- Format: FIELD|<TAG>VALUE für alle relevanten Felder
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                MASTER_DATA_SUB_TYPE || 
                '|<COMPANY>' || COMPANY || 
                '|<C_SEARCH>' || SUPPLIER_SEARCH_TERM || 
                '|<NAME>' || ADDRESS_NAME || 
                '|<NAME2>' || ADDRESS_NAME2 || 
                '|<NAME3>' || ADDRESS_NAME3 || 
                '|<STREET>' || ADDRESS_STREET || 
                '|<NO>' || ADDRESS_STREET_NO || 
                '|<ZIP>' || ADDRESS_Z_I_P_CODE || 
                '|<CITY>' || ADDRESS_CITY || 
                '|<COUNTRY>' || ADDRESS_COUNTRY || 
                '|<PHONE>' || ADDRESS_TELEPHONE || 
                '|<MAIL>' || ADDRESS_E_MAIL || 
                '|<A_SEARCH>' || ADDRESS_SEARCH_TERM || 
                '|<URL>' || ADDRESS_U_R_L || 
                '|<C_INDUSTRY>' || SUPPLIER_INDUSTRY || 
                '|<C_CREDIT>' || SUPPLIER_CREDIT_TERMS_DESC || 
                '|<C_PAYMENT>' || SUPPLIER_PAYMENT_METHOD
            ) WITH ' '
        ) AS FULL_T
    FROM
        $schema.$table
    WHERE
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'SUPPLIER'
),

-- ----------------------------------------------------------------------------
-- CTE 2: PROZESSRELEVANTE LIEFERANTEN (proc_src)
-- Identifiziert Lieferanten, die in Geschäftsprozessen tatsächlich verwendet werden
-- ----
proc_src AS (
    SELECT DISTINCT
        TRIM(CAST(COMPANY AS NVARCHAR(256))) AS COMPANY,
        TRIM(CAST(SUPPLIER_I_D AS NVARCHAR(256))) AS SUPPLIER_I_D
    FROM
        $schema."pa_export"
    WHERE
        SUPPLIER_I_D IS NOT NULL
),

-- ----------------------------------------------------------------------------
-- CTE 3: GEFILTERTE LIEFERANTEN (joined)
-- Verknüpft Stammdaten mit prozessrelevanten Lieferanten (INNER JOIN)
-- Ergebnis: Nur Lieferanten, die auch in Prozessen verwendet werden
-- ----
joined AS (
    SELECT
        c.*
    FROM
        supp_src c
        INNER JOIN proc_src p 
            ON c.COMPANY = p.COMPANY
            AND c.SUPPLIER_I_D = p.SUPPLIER_I_D
),

-- ----------------------------------------------------------------------------
-- CTE 4: DATENQUALITÄTSPRÜFUNGEN (checks)
-- Führt 16 umfassende Validierungen für alle relevanten Felder durch
-- ----
checks AS (
    SELECT
        j.*,
        (
            -- ================================================================
            -- PRÜFUNG 1: ADDRESS_NAME 1-3 (Vollständiger Name)
            -- ================================================================
            CASE
                WHEN FULLNAME_T IS NULL OR FULLNAME_T = '' 
                    THEN '|NAME 1-3 empty'
                WHEN ADDRESS_NAME != TRIM(ADDRESS_NAME)
                    AND ADDRESS_NAME2 != TRIM(ADDRESS_NAME2)
                    AND ADDRESS_NAME3 != TRIM(ADDRESS_NAME3) 
                    THEN '|NAME 1-3 with whitespaces'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|NAME 1-3 no letters'
                WHEN FULLNAME_T NOT LIKE_REGEXPR '^[0-9\p{L}\s\-&\.,/()#:]+' FLAG 'i' 
                    THEN '|NAME 1-3 invalid'
                WHEN FULLNAME_T LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|NAME 1-3 obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 2: ADDRESS_STREET (Straßenname)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET) = '' OR ADDRESS_STREET IS NULL 
                    THEN '|ADDRESS_STREET empty'
                WHEN ADDRESS_STREET != TRIM(ADDRESS_STREET) 
                    THEN '|ADDRESS_STREET with whitespaces'
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|ADDRESS_STREET no letters'
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$' FLAG 'i' 
                    THEN '|ADDRESS_STREET invalid'
                WHEN ADDRESS_STREET LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|ADDRESS_STREET obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 3: ADDRESS_STREET_NO (Hausnummer - deaktiviert)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET_NO) = '' OR ADDRESS_STREET_NO IS NULL 
                    THEN '|ADDRESS_STREET_NO empty'
                WHEN ADDRESS_STREET_NO != TRIM(ADDRESS_STREET_NO) 
                    THEN '|ADDRESS_STREET_NO with whitespaces'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '|ADDRESS_STREET_NO no numbers'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '^\s*\p{N}+[\p{L}\s\-\/\.]*(\p{N}+)?[\p{L}]?$' FLAG 'i' 
                    THEN '|ADDRESS_STREET_NO invalid'
                WHEN ADDRESS_STREET_NO LIKE_REGEXPR 'n\.?a\.?' FLAG 'i' 
                    THEN '|ADDRESS_STREET_NO obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 4: ADDRESS_SEARCH_TERM (Adress-Suchbegriff)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_SEARCH_TERM) = '' OR ADDRESS_SEARCH_TERM IS NULL 
                    THEN '|ADDRESS_SEARCH_TERM empty'
                WHEN ADDRESS_SEARCH_TERM != TRIM(ADDRESS_SEARCH_TERM) 
                    THEN '|ADDRESS_SEARCH_TERM with whitespaces'
                WHEN ADDRESS_SEARCH_TERM NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|ADDRESS_SEARCH_TERM no letters'
                WHEN ADDRESS_SEARCH_TERM NOT LIKE_REGEXPR '[0-9\p{L}\s-]' FLAG 'i' 
                    THEN '|ADDRESS_SEARCH_TERM invalid'
                WHEN ADDRESS_SEARCH_TERM LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|ADDRESS_SEARCH_TERM obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 5: ADDRESS_Z_I_P_CODE (Postleitzahl)
            -- ================================================================
            CASE
                -- Basis-Validierungen
                WHEN TRIM(ADDRESS_Z_I_P_CODE) = '' OR ADDRESS_Z_I_P_CODE IS NULL 
                    THEN '|ZIP empty'
                WHEN ADDRESS_Z_I_P_CODE != TRIM(ADDRESS_Z_I_P_CODE) 
                    THEN '|ZIP with whitespaces'
                WHEN ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '|ZIP no numbers'
                
                -- Länderspezifische Formate (Spezial)
                WHEN ADDRESS_COUNTRY = 'NL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}[\s]?[A-Za-z]{2}$' 
                    THEN '|ZIP pattern <> NL'  -- NL: 1234 AB
                WHEN ADDRESS_COUNTRY = 'PL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{2}-?[\p{N}]{3}$' 
                    THEN '|ZIP pattern <> PL'  -- PL: 12-345
                WHEN ADDRESS_COUNTRY = 'PT' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}-?[\p{N}]{3}$' 
                    THEN '|ZIP pattern <> PT'  -- PT: 1234-567
                WHEN ADDRESS_COUNTRY = 'GB' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z]{1,2}[\p{N}][A-Za-z0-9]?[\s]?[\p{N}][A-Za-z]{2}$' 
                    THEN '|ZIP pattern <> GB'  -- GB: SW1A 1AA
                WHEN ADDRESS_COUNTRY = 'CA' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][\p{N}][A-Za-z][\s]?[\p{N}][A-Za-z][\p{N}]$' 
                    THEN '|ZIP pattern <> CA'  -- CA: K1A 0B1
                WHEN ADDRESS_COUNTRY = 'JP' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}-?[\p{N}]{4}$' 
                    THEN '|ZIP pattern <> JP'  -- JP: 123-4567
                WHEN ADDRESS_COUNTRY = 'TW' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}([\p{N}]{2})?$' 
                    THEN '|ZIP pattern <> TW'  -- TW: 123 oder 12345
                WHEN ADDRESS_COUNTRY = 'BR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([\p{N}]{8}|[\p{N}]{5}-[\p{N}]{3})$' 
                    THEN '|ZIP pattern <> BR'  -- BR: 12345-678
                WHEN ADDRESS_COUNTRY = 'IE' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][0-9A-Za-z][0-9A-Za-z][\s]?[0-9A-Za-z]{4}$' 
                    THEN '|ZIP pattern <> IE'  -- IE: D02 AF30
                WHEN ADDRESS_COUNTRY = 'AR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([A-Za-z][\p{N}]{4}[A-Za-z]{3}|[\p{N}]{4})$' 
                    THEN '|ZIP pattern <> AR'  -- AR: C1234ABC oder 1234
                WHEN ADDRESS_COUNTRY = 'CZ' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$' 
                    THEN '|ZIP pattern <> CZ'  -- CZ: 123 45
                WHEN ADDRESS_COUNTRY = 'SK' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$' 
                    THEN '|ZIP pattern <> SK'  -- SK: 123 45
                
                -- 5-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN (
                    'D', 'DE', 'ES', 'FR', 'IT', 'US', 'MX', 'MA', 'DZ', 'EG', 
                    'GR', 'TR', 'UA', 'TH', 'MY', 'PH', 'PE', 'JO', 'SA', 'TN', 
                    'MK', 'GT', 'HN', 'NI', 'SV', 'CR', 'PA', 'VE', 'GE', 'LT', 'LV'
                )
                AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{5}$' 
                    THEN '|ZIP 5d expected'
                
                -- 4-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN (
                    'AT', 'CH', 'DK', 'NO', 'SE', 'BE', 'LU', 'LI', 
                    'IS', 'AU', 'BA', 'ME', 'MM', 'KH', 'LA', 'NP'
                )
                AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}$' 
                    THEN '|ZIP 4d expected'
                
                -- 6-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN (
                    'RU', 'CN', 'IN', 'KZ', 'KG', 'UZ', 'TJ', 'TM', 
                    'VN', 'BY', 'SG', 'CO', 'CL'
                )
                AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{6}$' 
                    THEN '|ZIP 6d expected'
                
                -- 7-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN ('IR')
                AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{7}$' 
                    THEN '|ZIP 7d expected'
                
                -- 3-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN ('IS')
                AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}$' 
                    THEN '|ZIP 3d expected'
                
                -- Test/Platzhalter-PLZ
                WHEN ADDRESS_Z_I_P_CODE LIKE_REGEXPR '(00000|99999)' 
                    THEN '|ZIP obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 6: ADDRESS_CITY (Stadt)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_CITY) = '' OR ADDRESS_CITY IS NULL 
                    THEN '|CITY empty'
                WHEN ADDRESS_CITY != TRIM(ADDRESS_CITY) 
                    THEN '|CITY with whitespaces'
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|CITY no letters'
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$' 
                    THEN '|CITY invalid'
                WHEN ADDRESS_CITY LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|CITY obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 7: ADDRESS_COUNTRY (Land)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_COUNTRY) = '' OR ADDRESS_COUNTRY IS NULL 
                    THEN '|COUNTRY empty'
                WHEN ADDRESS_COUNTRY != TRIM(ADDRESS_COUNTRY) 
                    THEN '|COUNTRY with whitespaces'
                WHEN ADDRESS_COUNTRY NOT LIKE_REGEXPR '^[A-Z]{2}$' 
                    THEN '' -- Deaktiviert: '|COUNTRY invalid'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 8: ADDRESS_E_MAIL (E-Mail)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_E_MAIL) = '' OR ADDRESS_E_MAIL IS NULL 
                    THEN '|EMAIL empty'
                WHEN ADDRESS_E_MAIL != TRIM(ADDRESS_E_MAIL) 
                    THEN '|EMAIL with whitespaces'
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '[\p{L}@]' FLAG 'i' 
                    THEN '|EMAIL no @ and letters'
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '^[\p{L}\p{N}._%+-]+@[\p{L}\p{N}.-]+\.[\p{L}]{2,}$' FLAG 'i' 
                    THEN '|EMAIL invalid'
                WHEN ADDRESS_E_MAIL LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|EMAIL obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 9: ADDRESS_TELEPHONE (Telefon)
            -- ================================================================
            CASE
                WHEN TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)) = '' OR ADDRESS_TELEPHONE IS NULL 
                    THEN '|PHONE empty'
                WHEN ADDRESS_TELEPHONE != TRIM(ADDRESS_TELEPHONE) 
                    THEN '|PHONE with whitespaces'
                WHEN ADDRESS_TELEPHONE NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '|PHONE no numbers'
                WHEN ADDRESS_TELEPHONE NOT LIKE_REGEXPR '^\+?[1-9][0-9]{5,14}$' 
                    THEN '' -- Deaktiviert: '|PHONE invalid'
                WHEN ADDRESS_TELEPHONE LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|PHONE obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 10: ADDRESS_U_R_L (Website)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_U_R_L) = '' OR ADDRESS_U_R_L IS NULL 
                    THEN '' -- Deaktiviert: '|URL empty'
                WHEN ADDRESS_U_R_L != TRIM(ADDRESS_U_R_L) 
                    THEN '|URL with whitespaces'
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|URL no letters'
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '^(https?://)?([a-zA-Z0-9-]+\.){1,}([a-zA-Z]{2,})(\/[^\s]*)?$' 
                    THEN '|URL invalid'
                WHEN ADDRESS_U_R_L LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|URL obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 11: SUPPLIER_SEARCH_TERM (Lieferanten-Suchbegriff)
            -- ================================================================
            CASE
                WHEN TRIM(SUPPLIER_SEARCH_TERM) = '' OR SUPPLIER_SEARCH_TERM IS NULL 
                    THEN '|SUPPLIER_SEARCH_TERM empty'
                WHEN SUPPLIER_SEARCH_TERM != TRIM(SUPPLIER_SEARCH_TERM) 
                    THEN '|SUPPLIER_SEARCH_TERM with whitespaces'
                WHEN SUPPLIER_SEARCH_TERM NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|SUPPLIER_SEARCH_TERM no letters'
                WHEN SUPPLIER_SEARCH_TERM NOT LIKE_REGEXPR '[0-9\p{L}\s-]' FLAG 'i' 
                    THEN '|SUPPLIER_SEARCH_TERM invalid'
                WHEN SUPPLIER_SEARCH_TERM LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|SUPPLIER_SEARCH_TERM obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 12: SUPPLIER_INDUSTRY (Branche)
            -- ================================================================
            CASE
                WHEN TRIM(SUPPLIER_INDUSTRY) = '' OR SUPPLIER_INDUSTRY IS NULL 
                    THEN '|C_INDUSTRY empty'
                WHEN SUPPLIER_INDUSTRY != TRIM(SUPPLIER_INDUSTRY) 
                    THEN '|C_INDUSTRY with whitespaces'
                WHEN SUPPLIER_INDUSTRY NOT LIKE_REGEXPR '[\p{N}]' FLAG 'i' 
                    THEN '|C_INDUSTRY no numbers'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 13: SUPPLIER_CREDIT_TERMS_DESC (Zahlungsbedingungen)
            -- ================================================================
            CASE
                WHEN TRIM(SUPPLIER_CREDIT_TERMS_DESC) = '' OR SUPPLIER_CREDIT_TERMS_DESC IS NULL 
                    THEN '|SUPPLIER_CREDIT_TERMS_DESC empty'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 14: SUPPLIER_PAYMENT_METHOD (Zahlungsmethode)
            -- ================================================================
            CASE
                WHEN TRIM(SUPPLIER_PAYMENT_METHOD) = '' OR SUPPLIER_PAYMENT_METHOD IS NULL 
                    THEN '|SUPPLIER_PAYMENT_METHOD empty'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 15: SUPPLIER_CREATION_DATE
            -- Validiert Erstellungsdatum des Lieferanten-Stammsatzes
            -- ================================================================
            CASE
                WHEN SUPPLIER_CREATION_DATE IS NULL 
                    THEN '|CREATION_DATE empty'
                WHEN SUPPLIER_CREATION_DATE > CURRENT_DATE 
                    THEN '|CREATION_DATE in future'
                WHEN DAYS_BETWEEN(SUPPLIER_CREATION_DATE, CURRENT_DATE) / 365 > 100 
                    THEN '|CREATION_DATE too old'
                WHEN SUPPLIER_CREATION_DATE < CAST('1900-01-01' AS DATE) 
                    THEN '|CREATION_DATE before 1900'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 16: SUPPLIER_CHANGE_DATE
            -- Validiert Änderungsdatum des Lieferanten-Stammsatzes
            -- ================================================================
            CASE
                WHEN SUPPLIER_CHANGE_DATE IS NULL 
                    THEN '|CHANGE_DATE empty'
                WHEN SUPPLIER_CHANGE_DATE > CURRENT_DATE 
                    THEN '|CHANGE_DATE in future'
                WHEN SUPPLIER_CHANGE_DATE < SUPPLIER_CREATION_DATE 
                    THEN '|CHANGE_DATE < CREATION_DATE'
                WHEN DAYS_BETWEEN(SUPPLIER_CHANGE_DATE, CURRENT_DATE) / 365 > 100 
                    THEN '|CHANGE_DATE too old'
                WHEN SUPPLIER_CHANGE_DATE < CAST('1900-01-01' AS DATE) 
                    THEN '|CHANGE_DATE before 1900'
                ELSE ''
            END
        ) AS DEFICIENCY_DESCRIPTION
    FROM
        joined j
)

-- ----------------------------------------------------------------------------
-- FINAL SELECT: AUSGABE DER ERGEBNISSE
-- ----------------------------------------------------------------------------
-- Gibt die Top 25 Datensätze mit Mängeln aus, sortiert nach Schweregrad
-- ----------------------------------------------------------------------------
SELECT
---###TOPX###---
    'Supplier 01' AS RULENUMBER,
    'Supplier Full with Relevancy Check' AS RULENAME,
    DEFICIENCY_DESCRIPTION AS RULEDESCRIPTION,
    
    -- Anzahl der Fehler (zählt Pipe-Zeichen = Trennzeichen zwischen Fehlern)
    LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH '')) AS ERROREVALUATION,
    
    -- Tabelle und Bereich
    'S_Lieferant' AS AREA,
    -- Identifizierung des geprüften Feldes
    'Lieferant' AS RULEFIELD,
    
    -- Identifikation (ohne Punkte)
    REPLACE_REGEXPR('\.' IN SUPPLIER_I_D WITH '') AS IDENTIFIER,
    
    -- Beschreibungen
    FULLNAME_T AS DESCRIPTION,
    FULL_T AS DESCRIPTION2,
    
    -- Weitere Metadaten
    'Supplier' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Lieferant' AS FIELDNAME,
    'paSystem' AS PERSON,
    
    -- Status (check = Mängel gefunden, ok = keine Mängel)
    (
        CASE
            WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check' ELSE 'ok'
        END
    ) AS STATUS
FROM
    checks
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###FILTER###---
