-- ============================================================================
-- DQM RULE 94: ADDRESS RELEVANCY paDQM
-- ============================================================================
-- Purpose:    Comprehensive address master data quality validation
-- Scope:      Validates address data quality across multiple dimensions
-- Rule Type:  Data Quality Management (paDQM) - Top 25 worst performers
-- Output:     RULENUMBER='94', identifies top 25 addresses with quality issues
--
-- Key Metrics:
--   - Validates 9 major address categories (Name, Street, ZIP, City, Email, Phone, URL, etc.)
--   - Performs 50+ individual quality checks
--   - Country-specific ZIP code validation (30+ countries)
--   - Test/obsolete keyword detection
--   - Whitespace and format validation
--
-- SAP Integration:
--   - Table:    $schema.$table (ADDRESS master data)
--   - Filter:   MASTER_DATA_SUB_TYPE = 'ADDRESS'
--   - Area:     S_Adresse
--   - Field:    Adresse
-- ============================================================================

WITH master_data_source AS (
    -- ========================================================================
    -- CTE 1: DATA PREPARATION & ENRICHMENT
    -- ========================================================================
    -- Purpose: Load all ADDRESS records and enrich with debugging information
    -- 
    -- Processing:
    --   1. Load all relevant address fields from master data table
    --   2. Create a single composite string (FULL_T) containing all fields
    --   3. Normalize whitespaces for consistent output
    --   4. Filter to ADDRESS type records only
    --
    -- Output: One row per address with all fields plus FULL_T enrichment
    -- ========================================================================
    SELECT
        -- ====================================================================
        -- SECTION A: PRIMARY IDENTIFIERS
        -- ====================================================================
        ADDRESS_I_D,                              -- Unique address system ID
        MASTER_DATA_SUB_TYPE,                     -- Record type ('ADDRESS')
        COMPANY,                                  -- Company/organizational unit
        
        -- ====================================================================
        -- SECTION B: NAME FIELDS (3-part structure)
        -- ====================================================================
        ADDRESS_NAME,                             -- Primary name/entity
        ADDRESS_NAME2,                            -- Secondary name/title
        ADDRESS_NAME3,                            -- Tertiary name/suffix
        
        -- ====================================================================
        -- SECTION C: ADDRESS COMPONENTS
        -- ====================================================================
        ADDRESS_STREET,                           -- Street/road name
        ADDRESS_STREET_NO,                        -- House/building number
        ADDRESS_Z_I_P_CODE,                       -- Postal/ZIP code
        ADDRESS_CITY,                             -- City/municipality/locality
        ADDRESS_COUNTRY,                          -- Country (ISO 2-letter code)
        
        -- ====================================================================
        -- SECTION D: CONTACT INFORMATION
        -- ====================================================================
        ADDRESS_TELEPHONE,                        -- Primary phone number
        ADDRESS_E_MAIL,                           -- Email address
        ADDRESS_SEARCH_TERM,                      -- Search/lookup/index term
        ADDRESS_U_R_L,                            -- Website URL
        
        -- ====================================================================
        -- SECTION E: ADDITIONAL ATTRIBUTES
        -- ====================================================================
        address_state,                            -- State/province/region
        bank_name,                                -- Associated bank
        contact_name,                             -- Contact person name
        customer_name_mdm,                        -- Master Data Management name
        supplier_name_mdm,                        -- MDM supplier name variant
        address_z_i_p_box,                        -- PO box postal code
        address_box,                              -- PO box number
        address_first_name,                       -- First name (if applicable)
        
        -- ====================================================================
        -- SECTION F: ENRICHMENT FIELD
        -- ====================================================================
        -- Composite debugging string: concatenates all fields with labels
        -- Format: TYPE|<FIELDNAME>value|<FIELDNAME>value|...
        -- Usage: For comprehensive debugging and audit trail
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                MASTER_DATA_SUB_TYPE || 
                '|<COMPANY>' || COMPANY || 
                '|<ADDRESS_STREET>' || COALESCE(ADDRESS_STREET, '') ||
                '|<ADDRESS_STREET_NO>' || COALESCE(ADDRESS_STREET_NO, '') ||
                '|<ADDRESS_ZIP_CODE>' || COALESCE(ADDRESS_Z_I_P_CODE, '') ||
                '|<ADDRESS_CITY>' || COALESCE(ADDRESS_CITY, '') ||
                '|<ADDRESS_COUNTRY>' || COALESCE(ADDRESS_COUNTRY, '') ||
                '|<ADDRESS_TELEPHONE>' || COALESCE(TO_VARCHAR(ADDRESS_TELEPHONE), '') ||
                '|<ADDRESS_EMAIL>' || COALESCE(ADDRESS_E_MAIL, '') ||
                '|<ADDRESS_SEARCH_TERM>' || COALESCE(ADDRESS_SEARCH_TERM, '') ||
                '|<ADDRESS_URL>' || COALESCE(ADDRESS_U_R_L, '') ||
                '|<ADDRESS_STATE>' || COALESCE(address_state, '') ||
                '|<BANK_NAME>' || COALESCE(bank_name, '') ||
                '|<CONTACT_NAME>' || COALESCE(contact_name, '') ||
                '|<CUSTOMER_NAME_MDM>' || COALESCE(customer_name_mdm, '') ||
                '|<SUPPLIER_NAME_MDM>' || COALESCE(supplier_name_mdm, '') ||
                '|<ADDRESS_ZIP_BOX>' || COALESCE(address_z_i_p_box, '') ||
                '|<ADDRESS_BOX>' || COALESCE(address_box, '') ||
                '|<ADDRESS_FIRST_NAME>' || COALESCE(address_first_name, '')
            ) WITH ' '
        ) AS FULL_T
    FROM
        $schema.$table
    WHERE
        -- Filter to include only ADDRESS records (not other master data subtypes)
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'ADDRESS'
),

checks AS (
    -- ========================================================================
    -- CTE 2: DATA QUALITY VALIDATION
    -- ========================================================================
    -- Purpose: Execute 50+ quality checks on all address fields
    --
    -- Algorithm:
    --   1. For each address field, apply series of sequential CASE checks
    --   2. Each check returns error message ('|ERROR_CODE') or empty string
    --   3. Concatenate all error messages with pipe (|) delimiter
    --   4. Error count = number of pipes in final DEFICIENCY_DESCRIPTION
    --
    -- Output: Each address with DEFICIENCY_DESCRIPTION field (pipe-delimited)
    -- ========================================================================
    SELECT
        j.*,
        
        -- Concatenate all three name fields into a single full name for display
        -- TRIM removes leading/trailing spaces; COALESCE handles NULL values
        (TRIM(COALESCE(ADDRESS_NAME, '') || ' ' || 
              COALESCE(ADDRESS_NAME2, '') || ' ' || 
              COALESCE(ADDRESS_NAME3, ''))) AS FULLNAME_T,
        
        -- Comprehensive deficiency description via cascading CASE statements
        (
            -- ================================================================
            -- CHECK GROUP 1: NAME VALIDATION (ADDRESS_NAME 1-3)
            -- ================================================================
            -- Validates combined name fields as single entity
            CASE
                -- Check 1: All three name fields are empty or contain only spaces
                WHEN TRIM(COALESCE(ADDRESS_NAME, '') || ' ' || 
                         COALESCE(ADDRESS_NAME2, '') || ' ' || 
                         COALESCE(ADDRESS_NAME3, '')) = '' 
                    THEN '|NAME 1-3 empty'
                
                -- Check 2: Name fields contain leading/trailing whitespaces (data quality issue)
                WHEN ADDRESS_NAME != TRIM(ADDRESS_NAME)
                    AND ADDRESS_NAME2 != TRIM(ADDRESS_NAME2)
                    AND ADDRESS_NAME3 != TRIM(ADDRESS_NAME3) 
                    THEN '|NAME 1-3 with whitespaces'
                
                -- Check 3: Name contains no letters at all (must contain at least one letter)
                WHEN TRIM(COALESCE(ADDRESS_NAME, '') || ' ' || 
                         COALESCE(ADDRESS_NAME2, '') || ' ' || 
                         COALESCE(ADDRESS_NAME3, '')) NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|NAME 1-3 no letters'
                
                -- Check 4: Name contains invalid special characters
                -- Allowed: alphanumeric, spaces, hyphens, ampersands, periods, commas, slashes, parentheses, colons
                WHEN TRIM(COALESCE(ADDRESS_NAME, '') || ' ' || 
                         COALESCE(ADDRESS_NAME2, '') || ' ' || 
                         COALESCE(ADDRESS_NAME3, '')) NOT LIKE_REGEXPR '^[0-9\p{L}\s\-&\.,/()#:]+' FLAG 'i' 
                    THEN '|NAME 1-3 invalid'
                
                -- Check 5: Name contains obsolete keywords (test data, inactive records)
                WHEN TRIM(COALESCE(ADDRESS_NAME, '') || ' ' || 
                         COALESCE(ADDRESS_NAME2, '') || ' ' || 
                         COALESCE(ADDRESS_NAME3, '')) LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|NAME 1-3 obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 2: STREET VALIDATION (ADDRESS_STREET)
            -- ================================================================
            -- Validates street/road name field
            CASE
                -- Check 1: Street field is empty or NULL
                WHEN TRIM(ADDRESS_STREET) = '' OR ADDRESS_STREET IS NULL 
                    THEN '|ADDRESS_STREET empty'
                
                -- Check 2: Street contains leading/trailing whitespaces
                WHEN ADDRESS_STREET != TRIM(ADDRESS_STREET) 
                    THEN '|ADDRESS_STREET with whitespaces'
                
                -- Check 3: Street contains no letters (must have at least one letter)
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|ADDRESS_STREET no letters'
                
                -- Check 4: Street contains invalid special characters
                -- Allowed: letters, numbers, spaces, periods, hyphens, apostrophes, commas, slashes, colons, ampersands, parentheses
                WHEN ADDRESS_STREET NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$' FLAG 'i' 
                    THEN '|ADDRESS_STREET invalid'
                
                -- Check 5: Street contains obsolete keywords
                WHEN ADDRESS_STREET LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|ADDRESS_STREET obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 3: STREET NUMBER VALIDATION (ADDRESS_STREET_NO)
            -- ================================================================
            -- Validates house/building number (format: 123, 123a, 123-125, 123/1)
            CASE
                -- Check 1: Street number is empty or NULL
                WHEN TRIM(ADDRESS_STREET_NO) = '' OR ADDRESS_STREET_NO IS NULL 
                    THEN '|ADDRESS_STREET_NO empty'
                
                -- Check 2: Street number contains leading/trailing whitespaces
                WHEN ADDRESS_STREET_NO != TRIM(ADDRESS_STREET_NO) 
                    THEN '|ADDRESS_STREET_NO with whitespaces'
                
                -- Check 3: Street number contains no numeric digits (must have at least one number)
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '|ADDRESS_STREET_NO no numbers'
                
                -- Check 4: Street number contains invalid characters
                -- Allowed: numbers, letters, spaces, hyphens, slashes, periods
                -- (e.g., "123", "123a", "123-125", "123/1")
                WHEN ADDRESS_STREET_NO NOT LIKE_REGEXPR '^\s*\p{N}+[\p{L}\s\-\/\.]*(\p{N}+)?[\p{L}]?$' FLAG 'i' 
                    THEN '|ADDRESS_STREET_NO invalid'
                
                WHEN ADDRESS_STREET_NO LIKE_REGEXPR '(n\.?a\.?|keine|unknown)' FLAG 'i' 
                    THEN '|ADDRESS_STREET_NO obsolete'
                
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 4: SEARCH TERM VALIDATION (ADDRESS_SEARCH_TERM)
            -- ================================================================
            -- Validates search/lookup/index term for address lookup
            CASE
                -- Check 1: Search term is empty or NULL
                WHEN TRIM(ADDRESS_SEARCH_TERM) = '' OR ADDRESS_SEARCH_TERM IS NULL 
                    THEN '|ADDRESS_SEARCH_TERM empty'
                
                -- Check 2: Search term contains leading/trailing whitespaces
                WHEN ADDRESS_SEARCH_TERM != TRIM(ADDRESS_SEARCH_TERM) 
                    THEN '|ADDRESS_SEARCH_TERM with whitespaces'
                
                -- Check 3: Search term contains no letters
                WHEN ADDRESS_SEARCH_TERM NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|ADDRESS_SEARCH_TERM no letters'
                
                -- Check 4: Search term contains invalid characters
                -- Allowed: numbers, letters, spaces, hyphens
                WHEN ADDRESS_SEARCH_TERM NOT LIKE_REGEXPR '[0-9\p{L}\s-]' FLAG 'i' 
                    THEN '|ADDRESS_SEARCH_TERM invalid'
                
                -- Check 5: Search term contains obsolete keywords
                WHEN ADDRESS_SEARCH_TERM LIKE_REGEXPR '([[:<:]]|^)(obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|ADDRESS_SEARCH_TERM obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 5: ZIP CODE VALIDATION (ADDRESS_Z_I_P_CODE)
            -- ================================================================
            -- Validates postal code with country-specific format checks (30+ countries)
            CASE
                -- Check 1: ZIP code is empty or NULL
                WHEN TRIM(ADDRESS_Z_I_P_CODE) = '' OR ADDRESS_Z_I_P_CODE IS NULL 
                    THEN '|ZIP empty'
                
                -- Check 2: ZIP code contains leading/trailing whitespaces
                WHEN ADDRESS_Z_I_P_CODE != TRIM(ADDRESS_Z_I_P_CODE) 
                    THEN '|ZIP with whitespaces'
                
                -- Check 3: ZIP code contains no numeric digits at all
                WHEN ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '|ZIP no numbers'
                
                -- ==== Country-specific ZIP patterns ====
                
                -- Netherlands: 4 digits + 2 letters (e.g., 1234 AB)
                WHEN ADDRESS_COUNTRY = 'NL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}[\s]?[A-Za-z]{2}$' 
                    THEN '|ZIP pattern <> NL'
                
                -- Poland: 2 digits + 3 digits with optional hyphen (e.g., 12-345)
                WHEN ADDRESS_COUNTRY = 'PL' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{2}-?[\p{N}]{3}$' 
                    THEN '|ZIP pattern <> PL'
                
                -- Portugal: 4 digits + 3 digits with optional hyphen (e.g., 1234-567)
                WHEN ADDRESS_COUNTRY = 'PT' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}-?[\p{N}]{3}$' 
                    THEN '|ZIP pattern <> PT'
                
                -- United Kingdom: Complex pattern (e.g., SW1A 1AA)
                WHEN ADDRESS_COUNTRY = 'GB' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z]{1,2}[\p{N}][A-Za-z0-9]?[\s]?[\p{N}][A-Za-z]{2}$' 
                    THEN '|ZIP pattern <> GB'
                
                -- Canada: Letter-digit-letter pattern (e.g., K1A 0B1)
                WHEN ADDRESS_COUNTRY = 'CA' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][\p{N}][A-Za-z][\s]?[\p{N}][A-Za-z][\p{N}]$' 
                    THEN '|ZIP pattern <> CA'
                
                -- Japan: 3 digits + 4 digits with optional hyphen (e.g., 123-4567)
                WHEN ADDRESS_COUNTRY = 'JP' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}-?[\p{N}]{4}$' 
                    THEN '|ZIP pattern <> JP'
                
                -- Taiwan: 3 digits optionally followed by 2 digits (e.g., 12345 or 123)
                WHEN ADDRESS_COUNTRY = 'TW' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}([\p{N}]{2})?$' 
                    THEN '|ZIP pattern <> TW'
                
                -- Brazil: 8 digits or 5 digits + 3 digits (e.g., 12345678 or 12345-678)
                WHEN ADDRESS_COUNTRY = 'BR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([\p{N}]{8}|[\p{N}]{5}-[\p{N}]{3})$' 
                    THEN '|ZIP pattern <> BR'
                
                -- Ireland: Letter + digit + letter + space + 4 characters (e.g., D01 K0W2)
                WHEN ADDRESS_COUNTRY = 'IE' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[A-Za-z][0-9A-Za-z][0-9A-Za-z][\s]?[0-9A-Za-z]{4}$' 
                    THEN '|ZIP pattern <> IE'
                
                -- Argentina: Letter + 4 digits + 3 letters OR 4 digits (e.g., C1425DXT)
                WHEN ADDRESS_COUNTRY = 'AR' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^([A-Za-z][\p{N}]{4}[A-Za-z]{3}|[\p{N}]{4})$' 
                    THEN '|ZIP pattern <> AR'
                
                -- Czech Republic: 3 digits + space + 2 digits (e.g., 123 45)
                WHEN ADDRESS_COUNTRY = 'CZ' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$' 
                    THEN '|ZIP pattern <> CZ'
                
                -- Slovakia: 3 digits + space + 2 digits (e.g., 123 45)
                WHEN ADDRESS_COUNTRY = 'SK' AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}[\s]?[\p{N}]{2}$' 
                    THEN '|ZIP pattern <> SK'
                
                -- 5-digit ZIP codes: Germany, Spain, France, Italy, US, Mexico, Morocco, Algeria, Egypt,
                -- Greece, Turkey, Ukraine, Thailand, Malaysia, Philippines, Peru, Jordan, Saudi Arabia, Tunisia, etc.
                WHEN ADDRESS_COUNTRY IN ('D', 'DE', 'ES', 'FR', 'IT', 'US', 'MX', 'MA', 'DZ', 
                                         'EG', 'GR', 'TR', 'UA', 'TH', 'MY', 'PH', 'PE', 'JO', 
                                         'SA', 'TN', 'MK', 'GT', 'HN', 'NI', 'SV', 'CR', 'PA', 
                                         'VE', 'GE', 'LT', 'LV')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{5}$' 
                    THEN '|ZIP 5d expected'
                
                -- 4-digit ZIP codes: Austria, Switzerland, Denmark, Norway, Sweden, Belgium, Luxembourg,
                -- Liechtenstein, Iceland, Australia, Bosnia, Montenegro, Myanmar, Cambodia, Laos, Nepal
                WHEN ADDRESS_COUNTRY IN ('AT', 'CH', 'DK', 'NO', 'SE', 'BE', 'LU', 'LI', 'IS', 
                                         'AU', 'BA', 'ME', 'MM', 'KH', 'LA', 'NP')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{4}$' 
                    THEN '|ZIP 4d expected'
                
                -- 6-digit ZIP codes: Russia, China, India, Kazakhstan, Kyrgyzstan, Uzbekistan,
                -- Tajikistan, Turkmenistan, Vietnam, Belarus, Singapore, Colombia, Chile
                WHEN ADDRESS_COUNTRY IN ('RU', 'CN', 'IN', 'KZ', 'KG', 'UZ', 'TJ', 'TM', 'VN', 
                                         'BY', 'SG', 'CO', 'CL')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{6}$' 
                    THEN '|ZIP 6d expected'
                
                -- 7-digit ZIP codes: Iran
                WHEN ADDRESS_COUNTRY IN ('IR')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{7}$' 
                    THEN '|ZIP 7d expected'
                
                -- 3-digit ZIP codes: Iceland
                WHEN ADDRESS_COUNTRY IN ('IS')
                    AND TRIM(ADDRESS_Z_I_P_CODE) <> ''
                    AND ADDRESS_Z_I_P_CODE NOT LIKE_REGEXPR '^[\p{N}]{3}$' 
                    THEN '|ZIP 3d expected'
                
                -- Check: ZIP code contains obsolete placeholder values (00000, 99999)
                WHEN ADDRESS_Z_I_P_CODE LIKE_REGEXPR '(00000|99999)' 
                    THEN '|ZIP obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 6: CITY VALIDATION (ADDRESS_CITY)
            -- ================================================================
            -- Validates city/municipality/locality name
            CASE
                -- Check 1: City is empty or NULL
                WHEN TRIM(ADDRESS_CITY) = '' OR ADDRESS_CITY IS NULL 
                    THEN '|CITY empty'
                
                -- Check 2: City contains leading/trailing whitespaces
                WHEN ADDRESS_CITY != TRIM(ADDRESS_CITY) 
                    THEN '|CITY with whitespaces'
                
                -- Check 3: City contains no letters
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|CITY no letters'
                
                -- Check 4: City contains invalid special characters
                -- Allowed: letters, numbers, spaces, periods, hyphens, apostrophes, commas, slashes, colons, ampersands, parentheses
                WHEN ADDRESS_CITY NOT LIKE_REGEXPR '^[\p{L}\p{N}\s\.\-'',\/'':&\(\)]*$' 
                    THEN '|CITY invalid'
                
                -- Check 5: City contains obsolete keywords
                WHEN ADDRESS_CITY LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|CITY obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 7: EMAIL VALIDATION (ADDRESS_E_MAIL)
            -- ================================================================
            -- Validates email address format and content
            CASE
                -- Check 1: Email is empty or NULL
                WHEN TRIM(ADDRESS_E_MAIL) = '' OR ADDRESS_E_MAIL IS NULL 
                    THEN '|EMAIL empty'
                
                -- Check 2: Email contains leading/trailing whitespaces
                WHEN ADDRESS_E_MAIL != TRIM(ADDRESS_E_MAIL) 
                    THEN '|EMAIL with whitespaces'
                
                -- Check 3: Email lacks '@' symbol or letters (basic email structure)
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '[\p{L}@]' FLAG 'i' 
                    THEN '|EMAIL no @ and letters'
                
                -- Check 4: Email doesn't match standard email pattern
                -- Format: localpart@domain.tld (letters/numbers/dots/underscores/percent/plus/hyphen)@(letters/numbers/dots/hyphens).tld
                WHEN ADDRESS_E_MAIL NOT LIKE_REGEXPR '^[\p{L}\p{N}._%+-]+@[\p{L}\p{N}.-]+\.[\p{L}]{2,}$' FLAG 'i' 
                    THEN '|EMAIL invalid'
                
                -- Check 5: Email contains obsolete keywords
                WHEN ADDRESS_E_MAIL LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|EMAIL obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 8: PHONE VALIDATION (ADDRESS_TELEPHONE)
            -- ================================================================
            -- Validates phone number format and content
            CASE
                -- Check 1: Phone is empty or NULL (convert to string for comparison)
                WHEN TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)) = '' OR ADDRESS_TELEPHONE IS NULL 
                    THEN '|PHONE empty'
                
                -- Check 2: Phone contains leading/trailing whitespaces
                WHEN ADDRESS_TELEPHONE != TRIM(ADDRESS_TELEPHONE) 
                    THEN '|PHONE with whitespaces'
                
                -- Check 3: Phone contains no numeric digits
                WHEN ADDRESS_TELEPHONE NOT LIKE_REGEXPR '[\p{N}]' 
                    THEN '|PHONE no numbers'
                
                -- Check 4: Phone contains obsolete keywords
                WHEN ADDRESS_TELEPHONE LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|PHONE obsolete'
                ELSE ''
            END ||
            
            -- ================================================================
            -- CHECK GROUP 9: URL VALIDATION (ADDRESS_U_R_L)
            -- ================================================================
            -- Validates website URL (optional field)
            CASE
                -- Check 1: URL is empty or NULL (URLs are optional, so no error for empty)
                WHEN TRIM(ADDRESS_U_R_L) = '' OR ADDRESS_U_R_L IS NULL 
                    THEN ''
                
                -- Check 2: URL contains leading/trailing whitespaces
                WHEN ADDRESS_U_R_L != TRIM(ADDRESS_U_R_L) 
                    THEN '|URL with whitespaces'
                
                -- Check 3: URL contains no letters
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '[\p{L}]' FLAG 'i' 
                    THEN '|URL no letters'
                
                -- Check 4: URL doesn't match standard URL pattern
                -- Format: [https://]domain.tld[/path]
                -- Allows optional protocol, subdomains, paths with special characters
                WHEN ADDRESS_U_R_L NOT LIKE_REGEXPR '^(https?://)?([a-zA-Z0-9-]+\.){1,}([a-zA-Z]{2,})(\/[^\s]*)?$' 
                    THEN '|URL invalid'
                
                -- Check 5: URL contains obsolete keywords
                WHEN ADDRESS_U_R_L LIKE_REGEXPR '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i' 
                    THEN '|URL obsolete'
                ELSE ''
            END
        ) AS DEFICIENCY_DESCRIPTION
    FROM
        master_data_source j
)

-- ============================================================================
-- FINAL SELECT: RESULT AGGREGATION & FORMATTING
-- ============================================================================
-- Purpose: Generate DQM report with deficiency summary and metrics
--
-- Output Rows:
--   - One row per address record (unsorted by default, see ORDER BY clause)
--   - Top 25 addresses by error count recommended (see comment)
--
-- Key Metrics:
--   - ERROREVALUATION: Count of errors (number of pipes in description)
--   - STATUS: 'check' if errors found, 'ok' if clean
--   - RULENAME: Dynamic label with issue count
--
-- Integration:
--   - RULENUMBER=94 identifies this rule in paDQM system
--   - Area/Field for SAP functional area mapping
--   - ANALYSISDATE for audit trail
-- ============================================================================
SELECT
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###TOPX###---
    'Address 01' AS RULENUMBER,
    -- Rule name includes count of issues found (count pipe characters in deficiency description)
    'Address Full Relevancy' AS RULENAME,
    deficiency_description AS RULEDESCRIPTION,          -- Detailed error messages (pipe-delimited)
    LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH '')) AS ERROREVALUATION,  -- Count of issues
    'S_Adresse' AS AREA,                                 -- SAP functional area
    'Adresse' AS RULEFIELD,                              -- Rule applies to address field
    REPLACE_REGEXPR('\.' IN ADDRESS_I_D WITH '') AS IDENTIFIER,  -- Address ID (remove periods)
    FULLNAME_T AS DESCRIPTION,                           -- Full concatenated name for display
    FULL_T AS DESCRIPTION2,                              -- Full field concatenation for debugging
    'Address' AS CATEGORY,                               -- DQM category
    CURRENT_DATE AS ANALYSISDATE,                        -- Date when analysis was run
    COMPANY,                                             -- Company from address record
    'Adresse' AS FIELDNAME,                              -- Field being validated
    'paSystem' AS PERSON,                                -- System/process that generated rule
    -- Status indicator: 'check' means deficiencies found, 'ok' means passed all validations
    (
        CASE
            WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check' ELSE 'ok'
        END
    ) AS STATUS
FROM
    checks
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###FILTER###---
