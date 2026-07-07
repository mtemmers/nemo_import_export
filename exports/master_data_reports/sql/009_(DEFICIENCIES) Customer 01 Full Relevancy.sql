-- ============================================================================
-- CUSTOMER RELEVANCY DATA QUALITY MANAGEMENT (paDQM)
-- ============================================================================
-- Zweck: Identifiziert die 25 Kunden mit den meisten Datenqualitätsmängeln,
--        die aktiv in Geschäftsprozessen verwendet werden
--
-- Geprüfte Pflichtfelder:
--   - Adressdaten: NAME(1-3), STREET, STREET_NO, SEARCH_TERM, ZIP, CITY, 
--                  COUNTRY, TELEPHONE, EMAIL
--   - Kundendaten: SEARCH_TERM, INDUSTRY, CREDIT_TERMS_DESC, 
--                  PAYMENT_METHOD, PRICE_GROUP
--   - Metadaten: CUSTOMER_CREATION_DATE, CUSTOMER_CHANGE_DATE,
--                CUSTOMER_CREATION_USER, CUSTOMER_CHANGE_USER
-- ============================================================================

-- ----------------------------------------------------------------------------
-- CTE 1: KUNDENSTAMMDATEN (cust_src)
-- Lädt alle relevanten Kundendaten und erstellt Volltext-Konkatenationen
-- ----------------------------------------------------------------------------
WITH cust_src AS (
    SELECT
        -- Primärschlüssel
        ADDRESS_I_D,
        CUSTOMER_I_D,
        MASTER_DATA_SUB_TYPE,
        COMPANY,
        
        -- Adressfelder
        ADDRESS_NAME,
        ADDRESS_NAME2,
        ADDRESS_NAME3,
        ADDRESS_STREET,
        ADDRESS_STREET_NO,
        ADDRESS_Z_I_P_CODE,
        ADDRESS_CITY,
        ADDRESS_COUNTRY,
        ADDRESS_TELEPHONE,
        ADDRESS_E_MAIL,
        ADDRESS_SEARCH_TERM,
        ADDRESS_U_R_L,
        
        -- Kundenfelder
        CUSTOMER_SEARCH_TERM,
        CUSTOMER_INDUSTRY,
        CUSTOMER_CREDIT_TERMS_DESC,
        CUSTOMER_CREDIT_LIMIT_O_C,
        CUSTOMER_PAYMENT_METHOD,
        CUSTOMER_PRICE_GROUP,
        
        -- Metadaten
        CUSTOMER_CHANGE_DATE,
        CUSTOMER_CHANGE_USER,
        CUSTOMER_CREATION_DATE,
        CUSTOMER_CREATION_USER,
        
        -- Hilfsspalte: Vollständiger Name (NAME1 + NAME2 + NAME3)
        -- Mehrfache Leerzeichen werden durch einzelnes Leerzeichen ersetzt
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                COALESCE(ADDRESS_NAME, '') || ' ' || 
                COALESCE(ADDRESS_NAME2, '') || ' ' || 
                COALESCE(ADDRESS_NAME3, '')
            ) WITH ' '
        ) AS FULLNAME_T,
        
        -- Hilfsspalte: Vollständiger Datensatz als strukturierter String
        -- Format: FIELD|<TAG>VALUE für Debug- und Analysezwecke
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                MASTER_DATA_SUB_TYPE || 
                '|<COMPANY>' || COMPANY || 
                '|<C_SEARCH>' || CUSTOMER_SEARCH_TERM || 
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
                '|<C_INDUSTRY>' || CUSTOMER_INDUSTRY || 
                '|<C_CREDIT>' || CUSTOMER_CREDIT_TERMS_DESC || 
                '|<C_CREDIT_LIMIT>' || CUSTOMER_CREDIT_LIMIT_O_C || 
                '|<C_PAYMENT>' || CUSTOMER_PAYMENT_METHOD || 
                '|<C_PRICEGROUP>' || CUSTOMER_PRICE_GROUP
            ) WITH ' '
        ) AS FULL_T
    FROM
        $schema.$table
    WHERE
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'CUSTOMER'
),

-- ----------------------------------------------------------------------------
-- CTE 2: PROZESSRELEVANTE KUNDEN (proc_src)
-- Identifiziert Kunden, die in Geschäftsprozessen tatsächlich verwendet werden
-- ----------------------------------------------------------------------------
proc_src AS (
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
        cust_src c
    INNER JOIN proc_src p 
        ON c.COMPANY = p.COMPANY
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
            -- PRÜFUNG 1: ADDRESS_NAME (1-3)
            -- Validiert die kombinierten Namensfelder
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
            -- PRÜFUNG 2: ADDRESS_STREET
            -- Validiert Straßenname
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
            -- PRÜFUNG 3: ADDRESS_STREET_NO
            -- Validiert Hausnummer (OPTIONAL - alle Prüfungen deaktiviert)
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_STREET_NO) = '' OR ADDRESS_STREET_NO IS NULL 
                    THEN '' -- Deaktiviert: '|ADDRESS_STREET_NO empty'
                WHEN ADDRESS_STREET_NO != TRIM(ADDRESS_STREET_NO) 
                    THEN '' -- Deaktiviert: '|ADDRESS_STREET_NO with whitespaces'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '' -- Deaktiviert: '|ADDRESS_STREET_NO no numbers'
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '^\s*\p{N}+[\p{L}\s\-\/\.]*(\p{N}+)?[\p{L}]?$' FLAG 'i' 
                    THEN '' -- Deaktiviert: '|ADDRESS_STREET_NO invalid'
                WHEN ADDRESS_STREET_NO LIKE_REGEXPR 'n\.?a\.?' FLAG 'i' 
                    THEN '' -- Deaktiviert: '|ADDRESS_STREET_NO obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 4: ADDRESS_SEARCH_TERM
            -- Validiert Adress-Suchbegriff
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_SEARCH_TERM) = '' OR ADDRESS_SEARCH_TERM IS NULL 
                    THEN '' -- Deaktiviert: '|ADDRESS_SEARCH_TERM empty'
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
            -- PRÜFUNG 5: ADDRESS_Z_I_P_CODE
            -- Validiert Postleitzahl mit länderspezifischen Mustern
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_Z_I_P_CODE) = '' OR ADDRESS_Z_I_P_CODE IS NULL 
                    THEN '|ZIP empty'
                WHEN ADDRESS_Z_I_P_CODE != TRIM(ADDRESS_Z_I_P_CODE) 
                    THEN '|ZIP with whitespaces'
                WHEN ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '|ZIP no numbers'
                
                -- Länderspezifische PLZ-Muster
                WHEN ADDRESS_COUNTRY = 'NL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}[\s]?[A-Za-z]{2}$' 
                    THEN '|ZIP pattern <> NL'  -- Format: 1234 AB
                    
                WHEN ADDRESS_COUNTRY = 'PL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{2}-?[\p{N}]{3}$' 
                    THEN '|ZIP pattern <> PL'  -- Format: 12-345
                    
                WHEN ADDRESS_COUNTRY = 'PT' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}-?[\p{N}]{3}$' 
                    THEN '|ZIP pattern <> PT'  -- Format: 1234-567
                    
                WHEN ADDRESS_COUNTRY = 'GB' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z]{1,2}[\p{N}][A-Za-z0-9]?[\s]?[\p{N}][A-Za-z]{2}$' 
                    THEN '|ZIP pattern <> GB'  -- Format: SW1A 1AA
                    
                WHEN ADDRESS_COUNTRY = 'CA' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][\p{N}][A-Za-z][\s]?[\p{N}][A-Za-z][\p{N}]$' 
                    THEN '|ZIP pattern <> CA'  -- Format: K1A 0B1
                    
                WHEN ADDRESS_COUNTRY = 'JP' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}-?[\p{N}]{4}$' 
                    THEN '|ZIP pattern <> JP'  -- Format: 123-4567
                    
                WHEN ADDRESS_COUNTRY = 'TW' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}([\p{N}]{2})?$' 
                    THEN '|ZIP pattern <> TW'  -- Format: 123 oder 12345
                    
                WHEN ADDRESS_COUNTRY = 'BR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([\p{N}]{8}|[\p{N}]{5}-[\p{N}]{3})$' 
                    THEN '|ZIP pattern <> BR'  -- Format: 12345-678
                    
                WHEN ADDRESS_COUNTRY = 'IE' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][0-9A-Za-z][0-9A-Za-z][\s]?[0-9A-Za-z]{4}$' 
                    THEN '|ZIP pattern <> IE'  -- Format: D02 AF30
                    
                WHEN ADDRESS_COUNTRY = 'AR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([A-Za-z][\p{N}]{4}[A-Za-z]{3}|[\p{N}]{4})$' 
                    THEN '|ZIP pattern <> AR'  -- Format: C1234ABC oder 1234
                    
                WHEN ADDRESS_COUNTRY = 'CZ' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$' 
                    THEN '|ZIP pattern <> CZ'  -- Format: 123 45
                    
                WHEN ADDRESS_COUNTRY = 'SK' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$' 
                    THEN '|ZIP pattern <> SK'  -- Format: 123 45
                
                -- 5-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN ('D', 'DE', 'ES', 'FR', 'IT', 'US', 'MX', 'MA', 'DZ', 
                                         'EG', 'GR', 'TR', 'UA', 'TH', 'MY', 'PH', 'PE', 'JO', 
                                         'SA', 'TN', 'MK', 'GT', 'HN', 'NI', 'SV', 'CR', 'PA', 
                                         'VE', 'GE', 'LT', 'LV')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{5}$' 
                    THEN '|ZIP 5d expected'
                
                -- 4-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN ('AT', 'CH', 'DK', 'NO', 'SE', 'BE', 'LU', 'LI', 'IS', 
                                         'AU', 'BA', 'ME', 'MM', 'KH', 'LA', 'NP')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}$' 
                    THEN '|ZIP 4d expected'
                
                -- 6-stellige PLZ-Länder
                WHEN ADDRESS_COUNTRY IN ('RU', 'CN', 'IN', 'KZ', 'KG', 'UZ', 'TJ', 'TM', 'VN', 
                                         'BY', 'SG', 'CO', 'CL')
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
                
                -- Test-/Dummy-PLZ
                WHEN ADDRESS_Z_I_P_CODE LIKE_REGEXPR '(00000|99999)' 
                    THEN '|ZIP obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 6: ADDRESS_CITY
            -- Validiert Ortsname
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
            -- PRÜFUNG 7: ADDRESS_COUNTRY
            -- Validiert Ländercode (ISO 3166-1 alpha-2)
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
            -- PRÜFUNG 8: ADDRESS_E_MAIL
            -- Validiert E-Mail-Adresse
            -- ================================================================
            CASE
                WHEN TRIM(ADDRESS_E_MAIL) = '' OR ADDRESS_E_MAIL IS NULL 
                    THEN '' -- Deaktiviert: '|EMAIL empty'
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
            -- PRÜFUNG 9: ADDRESS_TELEPHONE
            -- Validiert Telefonnummer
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
            -- PRÜFUNG 10: ADDRESS_U_R_L
            -- Validiert Website-URL (OPTIONAL)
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
            -- PRÜFUNG 11: CUSTOMER_SEARCH_TERM
            -- Validiert Kunden-Suchbegriff
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_SEARCH_TERM) = '' OR CUSTOMER_SEARCH_TERM IS NULL 
                    THEN '|CUSTOMER_SEARCH_TERM empty'
                WHEN CUSTOMER_SEARCH_TERM != TRIM(CUSTOMER_SEARCH_TERM) 
                    THEN '|CUSTOMER_SEARCH_TERM with whitespaces'
                WHEN CUSTOMER_SEARCH_TERM NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|CUSTOMER_SEARCH_TERM no letters'
                WHEN CUSTOMER_SEARCH_TERM NOT LIKE_REGEXPR '[0-9\p{L}\s-]' FLAG 'i' 
                    THEN '|CUSTOMER_SEARCH_TERM invalid'
                WHEN CUSTOMER_SEARCH_TERM LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'  
                    THEN '|CUSTOMER_SEARCH_TERM obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 12: CUSTOMER_INDUSTRY
            -- Validiert Branchenschlüssel (Permitted values, case and chars)
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_INDUSTRY) = '' OR CUSTOMER_INDUSTRY IS NULL 
                    THEN '|C_INDUSTRY empty'
                WHEN CUSTOMER_INDUSTRY != TRIM(CUSTOMER_INDUSTRY) 
                    THEN '|C_INDUSTRY with whitespaces'
                WHEN CUSTOMER_INDUSTRY NOT LIKE_REGEXPR '^[A-Za-z0-9]+$' 
                    THEN '|C_INDUSTRY invalid chars'
                WHEN UPPER(TRIM(CUSTOMER_INDUSTRY)) NOT IN (
                    'AMB','ASM','AT','AUTO','AGRAR','BETRL','BMA','GMT','HT','HTB','INT',
                    'LEAS','LFR','LFT','MB','METL','MRT','MTK','NFZ','NL','OBFLL','OEM',
                    'PT','ROHL','SB','SFB','SFZ','TH','THI','THS','VKB','VERS','WIND',
                    'WT','WTA','WTO'
                )
                    THEN '|C_INDUSTRY invalid value'
                WHEN UPPER(TRIM(CUSTOMER_INDUSTRY)) IN ('GMT','HB','HT')
                    THEN '|C_INDUSTRY obsolete'
                WHEN CUSTOMER_INDUSTRY = LOWER(CUSTOMER_INDUSTRY)
                    THEN '|C_INDUSTRY lower_case'
                WHEN CUSTOMER_INDUSTRY != UPPER(CUSTOMER_INDUSTRY)
                    THEN '|C_INDUSTRY mixed_case'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 13: CUSTOMER_CREDIT_TERMS_DESC
            -- Validiert Kreditkonditionen
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_CREDIT_TERMS_DESC) = '' OR CUSTOMER_CREDIT_TERMS_DESC IS NULL 
                    THEN '|CUSTOMER_CREDIT_TERMS_DESC empty'
                ELSE ''
            END ||
            -- ================================================================
            -- PRÜFUNG 13b: CUSTOMER_CREDIT_LIMIT_O_C
            -- Validiert Kreditlimit: nicht leer, > 0, und kein Sentinel-Wert 999.999.000
            -- ================================================================
            CASE
                WHEN CUSTOMER_CREDIT_LIMIT_O_C IS NULL OR TRIM(TO_VARCHAR(CUSTOMER_CREDIT_LIMIT_O_C)) = ''
                    THEN '|CREDIT_LIMIT empty'
                WHEN CUSTOMER_CREDIT_LIMIT_O_C <= 0
                    THEN '|CREDIT_LIMIT <= 0'
                WHEN TO_VARCHAR(CUSTOMER_CREDIT_LIMIT_O_C) LIKE_REGEXPR '999[\.,]?999[\.,]?000'
                    THEN '|CREDIT_LIMIT sentinel 999.999.000'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 14: CUSTOMER_PAYMENT_METHOD
            -- Validiert Zahlungsmethode
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_PAYMENT_METHOD) = '' OR CUSTOMER_PAYMENT_METHOD IS NULL 
                    THEN '|CUSTOMER_PAYMENT_METHOD empty'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 15: CUSTOMER_PRICE_GROUP
            -- Validiert Preisgruppe
            -- ================================================================
            CASE
                WHEN TRIM(CUSTOMER_PRICE_GROUP) = '' OR CUSTOMER_PRICE_GROUP IS NULL 
                    THEN '|CUSTOMER_PRICE_GROUP empty'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 16: CUSTOMER_CREATION_DATE
            -- Validiert Erstellungsdatum des Kundenstammsatzes
            -- ================================================================
            CASE
                WHEN CUSTOMER_CREATION_DATE IS NULL 
                    THEN '|CREATION_DATE empty'
                WHEN CUSTOMER_CREATION_DATE > CURRENT_DATE 
                    THEN '|CREATION_DATE in future'
                WHEN DAYS_BETWEEN(CUSTOMER_CREATION_DATE, CURRENT_DATE) / 365 > 100 
                    THEN '|CREATION_DATE too old'
                WHEN CUSTOMER_CREATION_DATE < CAST('1900-01-01' AS DATE) 
                    THEN '|CREATION_DATE before 1900'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 17: CUSTOMER_CHANGE_DATE
            -- Validiert Änderungsdatum des Kundenstammsatzes
            -- ================================================================
            CASE
                WHEN CUSTOMER_CHANGE_DATE IS NULL 
                    THEN '|CHANGE_DATE empty'
                WHEN CUSTOMER_CHANGE_DATE > CURRENT_DATE 
                    THEN '|CHANGE_DATE in future'
                WHEN CUSTOMER_CHANGE_DATE < CUSTOMER_CREATION_DATE 
                    THEN '|CHANGE_DATE < CREATION_DATE'
                WHEN DAYS_BETWEEN(CUSTOMER_CHANGE_DATE, CURRENT_DATE) / 365 > 100 
                    THEN '|CHANGE_DATE too old'
                WHEN CUSTOMER_CHANGE_DATE < CAST('1900-01-01' AS DATE) 
                    THEN '|CHANGE_DATE before 1900'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 18: CUSTOMER_CREATION_USER
            -- Validiert Erstellungsbenutzer des Kundenstammsatzes
            -- ================================================================
            CASE
                WHEN CUSTOMER_CREATION_DATE IS NOT NULL 
                    AND (CUSTOMER_CREATION_USER IS NULL OR TRIM(CUSTOMER_CREATION_USER) = '')
                    THEN '|CREATION_USER empty'
                WHEN CUSTOMER_CREATION_USER != TRIM(CUSTOMER_CREATION_USER)
                    THEN '|CREATION_USER with whitespaces'
                WHEN CUSTOMER_CREATION_USER IS NOT NULL
                    AND LENGTH(TRIM(CUSTOMER_CREATION_USER)) < 3
                    THEN '|CREATION_USER too short'
                WHEN CUSTOMER_CREATION_USER IS NOT NULL
                    AND CUSTOMER_CREATION_USER NOT LIKE_REGEXPR '^[A-Za-z0-9_.]+$'
                    THEN '|CREATION_USER invalid chars'
                WHEN CUSTOMER_CREATION_USER LIKE_REGEXPR '([[:<:]]|^)(test|demo|admin|system|guest|default|invalid)([[:>:]]|$)' FLAG 'i'
                    THEN '|CREATION_USER test account'
                ELSE ''
            END ||
            
            -- ================================================================
            -- PRÜFUNG 19: CUSTOMER_CHANGE_USER
            -- Validiert Änderungsbenutzer des Kundenstammsatzes
            -- ================================================================
            CASE
                WHEN CUSTOMER_CHANGE_DATE IS NOT NULL 
                    AND (CUSTOMER_CHANGE_USER IS NULL OR TRIM(CUSTOMER_CHANGE_USER) = '')
                    THEN '|CHANGE_USER empty'
                WHEN CUSTOMER_CHANGE_USER != TRIM(CUSTOMER_CHANGE_USER)
                    THEN '|CHANGE_USER with whitespaces'
                WHEN CUSTOMER_CHANGE_USER IS NOT NULL
                    AND LENGTH(TRIM(CUSTOMER_CHANGE_USER)) < 3
                    THEN '|CHANGE_USER too short'
                WHEN CUSTOMER_CHANGE_USER IS NOT NULL
                    AND CUSTOMER_CHANGE_USER NOT LIKE_REGEXPR '^[A-Za-z0-9_.]+$'
                    THEN '|CHANGE_USER invalid chars'
                WHEN CUSTOMER_CHANGE_USER LIKE_REGEXPR '([[:<:]]|^)(test|demo|admin|system|guest|default|invalid)([[:>:]]|$)' FLAG 'i'
                    THEN '|CHANGE_USER test account'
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
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###TOPX###---
    'Customer 01' AS RULENUMBER,
    
    -- Regelname mit Anzahl der gefundenen Issues
    'Customer Full with Relevancy Check' AS RULENAME,
    
    DEFICIENCY_DESCRIPTION AS RULEDESCRIPTION,
    
    -- Fehleranzahl = Anzahl der Pipe-Zeichen ("|") im DEFICIENCY_DESCRIPTION
    LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH '')) AS ERROREVALUATION,
    
    'S_Kunde' AS AREA,
    'Kunde' AS RULEFIELD,
    
    -- Entfernt Punkte aus der Kunden-ID für eindeutige Identifikation
    REPLACE_REGEXPR('\.' IN CUSTOMER_I_D WITH '') AS IDENTIFIER,
    
    FULLNAME_T AS DESCRIPTION,
    FULL_T AS DESCRIPTION2,
    'Customer' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Kunde' AS FIELDNAME,
    'paSystem' AS PERSON,
    
    -- Status: "check" wenn Mängel vorhanden, sonst "ok"
    (
        CASE
            WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check'
            ELSE 'ok'
        END
    ) AS STATUS
FROM
    checks
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###FILTER###---
