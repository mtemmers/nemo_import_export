-- ================================================================================
-- RULE #95: supplier Contact Person Relevancy Check
-- ================================================================================
-- PURPOSE: Validate contact person data quality
-- SCOPE:   Contact persons linked to supplier accounts
-- CHECKS:  Title completeness, format, length, validity
-- ================================================================================

WITH supplier_contactperson_source AS (
    -- ========================================================================
    -- CTE 1: Extract and enrich contact person data
    -- ========================================================================
    SELECT
        -- SECTION A: PRIMARY IDENTIFIERS
        company,                                  -- Organizational unit
        contact_pers_i_d,                         -- Unique contact person ID
        MASTER_DATA_SUB_TYPE,                     -- Record type (CONTACTPERS)

        -- SECTION B: ACCOUNT & ASSIGNMENT INFORMATION
        contact_pers_display_order,               -- Display sequence
        contact_pers_account_area,                -- Account area (1=supplier)
        contact_pers_account,                     -- Linked supplier/supplier ID
        contact_pers_selection,                   -- Selection indicator

        -- SECTION C: PERSONAL INFORMATION
        contact_pers_titel,                       -- Title/salutation
        contact_pers_first_name,                  -- First name
        contact_pers_last_name,                   -- Family name

        -- SECTION D: CONTACT DETAILS
        contact_pers_e_mail,                      -- Email address
        contact_pers_name,                        -- Full/combined name
        contact_pers_telephone,                   -- Phone number

        -- SECTION E: BUSINESS INFORMATION
        contact_pers_function,                    -- Job title/function
        contact_pers_department,                  -- Department
        contact_pers_selection_code,              -- Selection code/classification

        -- SECTION F: AUDIT & COMPLIANCE
        contact_pers_robinson_check,              -- Robinson list flag (opt-out)
        contact_pers_creation_user,               -- Created by user
        contact_pers_creation_date,               -- Creation timestamp
        contact_pers_change_user,                 -- Modified by user
        contact_pers_change_date,                 -- Last modification timestamp
        contact_pers_company,                     -- Company context
        contact_pers_adress_no,                   -- Address link

        -- SECTION G: ENRICHMENT FIELDS (Calculated)
        -- Full name: Title + First Name + Last Name with normalized spacing
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                contact_pers_titel || ' ' || contact_pers_first_name || ' ' || contact_pers_last_name
            ) WITH ' '
        ) AS FULLNAME_T,

        -- Composite debug string: all fields with labels
        -- Format: TYPE|<FIELDNAME>value|<FIELDNAME>value|...
        REPLACE_REGEXPR(
            '\\s+' IN TRIM(
                MASTER_DATA_SUB_TYPE || '|<COMPANY>' || COMPANY || '|<CONTACT_PERS_I_D>' || COALESCE(TO_VARCHAR(CONTACT_PERS_I_D), '')
                || '|<CONTACT_PERS_DISPLAY_ORDER>' || COALESCE(TO_VARCHAR(CONTACT_PERS_DISPLAY_ORDER), '')
                || '|<CONTACT_PERS_ACCOUNT_AREA>' || COALESCE(TO_VARCHAR(CONTACT_PERS_ACCOUNT_AREA), '')
                || '|<CONTACT_PERS_ACCOUNT>' || COALESCE(TO_VARCHAR(CONTACT_PERS_ACCOUNT), '')
                || '|<CONTACT_PERS_SELECTION>' || COALESCE(CONTACT_PERS_SELECTION, '')
                || '|<CONTACT_PERS_TITEL>' || COALESCE(CONTACT_PERS_TITEL, '')
                || '|<CONTACT_PERS_FIRST_NAME>' || COALESCE(CONTACT_PERS_FIRST_NAME, '')
                || '|<CONTACT_PERS_LAST_NAME>' || COALESCE(CONTACT_PERS_LAST_NAME, '')
                || '|<CONTACT_PERS_E_MAIL>' || COALESCE(CONTACT_PERS_E_MAIL, '')
                || '|<CONTACT_PERS_NAME>' || COALESCE(CONTACT_PERS_NAME, '')
                || '|<CONTACT_PERS_TELEPHONE>' || COALESCE(CONTACT_PERS_TELEPHONE, '')
                || '|<CONTACT_PERS_FUNCTION>' || COALESCE(CONTACT_PERS_FUNCTION, '')
                || '|<CONTACT_PERS_DEPARTMENT>' || COALESCE(CONTACT_PERS_DEPARTMENT, '')
                || '|<CONTACT_PERS_SELECTION_CODE>' || COALESCE(TO_VARCHAR(CONTACT_PERS_SELECTION_CODE), '')
                || '|<CONTACT_PERS_ROBINSON_CHECK>' || COALESCE(CONTACT_PERS_ROBINSON_CHECK, '')
                || '|<CONTACT_PERS_COMPANY>' || COALESCE(TO_VARCHAR(CONTACT_PERS_COMPANY), '')
                || '|<CONTACT_PERS_ADRESS_NO>' || COALESCE(TO_VARCHAR(CONTACT_PERS_ADRESS_NO), '')
                || '|<CONTACT_PERS_CREATION_USER>' || COALESCE(CONTACT_PERS_CREATION_USER, '')
                || '|<CONTACT_PERS_CREATION_DATE>' || COALESCE(TO_VARCHAR(CONTACT_PERS_CREATION_DATE), '')
                || '|<CONTACT_PERS_CHANGE_USER>' || COALESCE(CONTACT_PERS_CHANGE_USER, '')
                || '|<CONTACT_PERS_CHANGE_DATE>' || COALESCE(TO_VARCHAR(CONTACT_PERS_CHANGE_DATE), '')
            ) WITH ' '
        ) AS FULL_T
    FROM
        $schema.$table
    -- WHERE
    --     -- Filter to contact persons type and supplier-related (account_area = 1)
    --     TRIM(UPPER(MASTER_DATA_SUB_TYPE)) = 'CONTACTPERS'
    --     AND contact_pers_account_area = '1'
),

process_source AS (
    -- ========================================================================
    -- CTE 2: Get valid supplier list for filtering
    -- ========================================================================
    SELECT DISTINCT
        TRIM(CAST(COMPANY AS NVARCHAR(256))) AS COMPANY,
        TRIM(CAST(SUPPLIER_I_D AS NVARCHAR(256))) AS SUPPLIER_I_D
    FROM
        $schema."pa_export"
    WHERE
        SUPPLIER_I_D IS NOT NULL
),

joined AS (
    -- ========================================================================
    -- CTE 3: Join contact persons with valid suppliers
    -- ========================================================================
    SELECT
        c.*
    FROM
        supplier_contactperson_source c
        INNER JOIN process_source p
            ON c.COMPANY = p.COMPANY
            AND p.SUPPLIER_I_D = c.contact_pers_account
),

checks AS (
    -- ========================================================================
    -- CTE 4: Apply data quality checks
    -- ========================================================================
    SELECT
        *,
        (
            CASE
                -- CHECK 1: Title - Completeness
                WHEN TRIM(contact_pers_titel) IS NULL
                    OR TRIM(contact_pers_titel) = ''
                    THEN '' --'|contact_pers_titel missing'

                -- CHECK 2: Title - Whitespace normalization
                WHEN contact_pers_titel != TRIM(contact_pers_titel)
                    THEN '|contact_pers_titel with whitespaces'

                -- CHECK 3: Title - Invalid characters (only allow letters, dots, umlauts, spaces)
                WHEN TRIM(contact_pers_titel) NOT LIKE_REGEXPR '^[\p{L}\.\s\-]*$' FLAG 'i'
                    AND TRIM(contact_pers_titel) IS NOT NULL
                    AND TRIM(contact_pers_titel) != ''
                    THEN '|contact_pers_titel invalid characters'

                -- CHECK 4: Title - Excessive length (max 50 chars)
                WHEN LENGTH(TRIM(contact_pers_titel)) > 50
                    THEN '|contact_pers_titel too long'

                -- CHECK 5: Title - Obsolete/invalid values
                WHEN TRIM(contact_pers_titel) LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)'
                    FLAG 'i'
                    AND TRIM(contact_pers_titel) IS NOT NULL
                    THEN '|contact_pers_titel obsolete'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 6: First Name - Completeness
                WHEN TRIM(contact_pers_first_name) IS NULL
                    OR TRIM(contact_pers_first_name) = ''
                    THEN '|contact_pers_first_name missing'

                -- CHECK 7: First Name - Whitespace normalization
                WHEN contact_pers_first_name != TRIM(contact_pers_first_name)
                    THEN '|contact_pers_first_name with whitespaces'

                -- CHECK 8: First Name - Invalid characters (only allow letters, umlauts, hyphens, apostrophes, spaces)
                WHEN TRIM(contact_pers_first_name) NOT LIKE_REGEXPR '^[\p{L}\s\-\x27]*$' FLAG 'i'
                    AND TRIM(contact_pers_first_name) IS NOT NULL
                    AND TRIM(contact_pers_first_name) != ''
                    THEN '|contact_pers_first_name invalid characters'

                -- CHECK 9: First Name - Excessive length (max 100 chars)
                WHEN LENGTH(TRIM(contact_pers_first_name)) > 100
                    THEN '|contact_pers_first_name too long'

                -- CHECK 10: First Name - Obsolete/invalid values
                WHEN TRIM(contact_pers_first_name) LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|n\.a\.|na|unknown|unbekannt|placeholder|xxx|yyy|zzz)([[:>:]]|$)'
                    FLAG 'i'
                    AND TRIM(contact_pers_first_name) IS NOT NULL
                    THEN '|contact_pers_first_name obsolete'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 11: Last Name - Completeness
                WHEN TRIM(contact_pers_last_name) IS NULL
                    OR TRIM(contact_pers_last_name) = ''
                    THEN '|contact_pers_last_name missing'

                -- CHECK 12: Last Name - Whitespace normalization
                WHEN contact_pers_last_name != TRIM(contact_pers_last_name)
                    THEN '|contact_pers_last_name with whitespaces'

                -- CHECK 13: Last Name - Invalid characters (only allow letters, umlauts, hyphens, apostrophes, spaces)
                WHEN TRIM(contact_pers_last_name) NOT LIKE_REGEXPR '^[\p{L}\s\-\x27]*$' FLAG 'i'
                    AND TRIM(contact_pers_last_name) IS NOT NULL
                    AND TRIM(contact_pers_last_name) != ''
                    THEN '|contact_pers_last_name invalid characters'

                -- CHECK 14: Last Name - Excessive length (max 100 chars)
                WHEN LENGTH(TRIM(contact_pers_last_name)) > 100
                    THEN '|contact_pers_last_name too long'

                -- CHECK 15: Last Name - Obsolete/invalid values
                WHEN TRIM(contact_pers_last_name) LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|n\.a\.|na|unknown|unbekannt|placeholder|xxx|yyy|zzz)([[:>:]]|$)'
                    FLAG 'i'
                    AND TRIM(contact_pers_last_name) IS NOT NULL
                    THEN '|contact_pers_last_name obsolete'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 16: Email - Completeness
                WHEN TRIM(contact_pers_e_mail) IS NULL
                    OR TRIM(contact_pers_e_mail) = ''
                    THEN '|contact_pers_e_mail missing'

                -- CHECK 17: Email - Whitespace normalization
                WHEN contact_pers_e_mail != TRIM(contact_pers_e_mail)
                    THEN '|contact_pers_e_mail with whitespaces'

                -- CHECK 18: Email - RFC 5322 format validation (simplified)
                WHEN TRIM(contact_pers_e_mail) NOT LIKE_REGEXPR '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' FLAG 'i'
                    AND TRIM(contact_pers_e_mail) IS NOT NULL
                    AND TRIM(contact_pers_e_mail) != ''
                    THEN '|contact_pers_e_mail invalid format'

                -- CHECK 19: Email - Excessive length (max 255 chars per RFC 5321)
                WHEN LENGTH(TRIM(contact_pers_e_mail)) > 255
                    THEN '|contact_pers_e_mail too long'

                -- CHECK 20: Email - Test/Placeholder patterns
                WHEN TRIM(contact_pers_e_mail) LIKE_REGEXPR
                    '([[:<:]]|^)(test@|demo@|example@|placeholder@|invalid@|noemail@|no-?reply@|noreply@|fake@|dummy@|xxx@|yyy@|zzz@|temp@|temporary@|sample@|no\.email@|notanemail@)'
                    FLAG 'i'
                    AND TRIM(contact_pers_e_mail) IS NOT NULL
                    THEN '|contact_pers_e_mail test placeholder'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 21: Combined Name - Completeness
                WHEN TRIM(contact_pers_name) IS NULL
                    OR TRIM(contact_pers_name) = ''
                    THEN '|contact_pers_name missing'

                -- CHECK 22: Combined Name - Whitespace normalization
                WHEN contact_pers_name != TRIM(contact_pers_name)
                    THEN '|contact_pers_name with whitespaces'

                -- CHECK 23: Combined Name - Invalid characters (allow letters, umlauts, hyphens, apostrophes, spaces, commas, dots)
                WHEN TRIM(contact_pers_name) NOT LIKE_REGEXPR '^[\p{L}\s\-\x27,\.]*$' FLAG 'i'
                    AND TRIM(contact_pers_name) IS NOT NULL
                    AND TRIM(contact_pers_name) != ''
                    THEN '|contact_pers_name invalid characters'

                -- CHECK 24: Combined Name - Excessive length (max 256 chars)
                WHEN LENGTH(TRIM(contact_pers_name)) > 256
                    THEN '|contact_pers_name too long'

                -- CHECK 25: Combined Name - Placeholder/invalid patterns
                WHEN TRIM(contact_pers_name) LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|n\.a\.|na|unknown|unbekannt|placeholder|xxx|yyy|zzz|no name|noname|name|n\.n\.|keine angabe)([[:>:]]|$)'
                    FLAG 'i'
                    AND TRIM(contact_pers_name) IS NOT NULL
                    THEN '|contact_pers_name invalid pattern'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 26: Telephone - Format check when not null (must contain only valid phone characters)
                WHEN TRIM(contact_pers_telephone) NOT LIKE_REGEXPR '^[+0-9\s\-\(\)\.]*$' FLAG 'i'
                    AND TRIM(contact_pers_telephone) IS NOT NULL
                    AND TRIM(contact_pers_telephone) != ''
                    THEN '|contact_pers_telephone invalid characters'

                -- CHECK 27: Telephone - Whitespace normalization
                WHEN contact_pers_telephone != TRIM(contact_pers_telephone)
                    AND TRIM(contact_pers_telephone) IS NOT NULL
                    AND TRIM(contact_pers_telephone) != ''
                    THEN '|contact_pers_telephone with whitespaces'

                -- CHECK 28: Telephone - Invalid format (must have at least 5 digits when provided)
                WHEN LENGTH(REPLACE_REGEXPR('[^0-9]' IN TRIM(contact_pers_telephone) WITH '')) < 5
                    AND TRIM(contact_pers_telephone) IS NOT NULL
                    AND TRIM(contact_pers_telephone) != ''
                    THEN '|contact_pers_telephone too short'

                -- CHECK 29: Telephone - Excessive length (max 30 chars including formatting)
                WHEN LENGTH(TRIM(contact_pers_telephone)) > 30
                    AND TRIM(contact_pers_telephone) IS NOT NULL
                    THEN '|contact_pers_telephone too long'

                -- CHECK 30: Telephone - Test/Placeholder patterns
                WHEN TRIM(contact_pers_telephone) LIKE_REGEXPR
                    '([[:<:]]|^)(test|demo|example|placeholder|invalid|fake|dummy|xxx|yyy|zzz|temp|temporary|sample|no phone|nophone|000|111|222|333|444|555|666|777|888|999)([[:>:]]|$)'
                    FLAG 'i'
                    AND TRIM(contact_pers_telephone) IS NOT NULL
                    AND TRIM(contact_pers_telephone) != ''
                    THEN '|contact_pers_telephone invalid pattern'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 31: Function/Job Title - Whitespace normalization (when not null)
                WHEN contact_pers_function != TRIM(contact_pers_function)
                    AND TRIM(contact_pers_function) IS NOT NULL
                    AND TRIM(contact_pers_function) != ''
                    THEN '|contact_pers_function with whitespaces'

                -- CHECK 32: Function/Job Title - Invalid characters (allow letters, umlauts, hyphens, apostrophes, spaces, slashes, dots, commas)
                WHEN TRIM(contact_pers_function) NOT LIKE_REGEXPR '^[\p{L}\s\-\x27,\.\/]*$' FLAG 'i'
                    AND TRIM(contact_pers_function) IS NOT NULL
                    AND TRIM(contact_pers_function) != ''
                    THEN '|contact_pers_function invalid characters'

                -- CHECK 33: Function/Job Title - Excessive length (max 150 chars)
                WHEN LENGTH(TRIM(contact_pers_function)) > 150
                    AND TRIM(contact_pers_function) IS NOT NULL
                    THEN '|contact_pers_function too long'

                -- CHECK 34: Function/Job Title - Placeholder/invalid patterns
                WHEN TRIM(contact_pers_function) LIKE_REGEXPR
                    '([[:<:]]|^)(test|keine angabe|no function|nofunction|not defined|undefined|n\.a\.|na|unknown|unbekannt|placeholder|xxx|yyy|zzz|tbd|to be defined)([[:>:]]|$)'
                    FLAG 'i'
                    AND TRIM(contact_pers_function) IS NOT NULL
                    AND TRIM(contact_pers_function) != ''
                    THEN '|contact_pers_function invalid pattern'

                -- CHECK 35: Function/Job Title - Minimum content (when provided, must be at least 2 characters)
                WHEN LENGTH(TRIM(contact_pers_function)) = 1
                    AND TRIM(contact_pers_function) IS NOT NULL
                    THEN '|contact_pers_function too short'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 36: Department - Whitespace normalization (when not null)
                WHEN contact_pers_department != TRIM(contact_pers_department)
                    AND TRIM(contact_pers_department) IS NOT NULL
                    AND TRIM(contact_pers_department) != ''
                    THEN '|contact_pers_department with whitespaces'

                -- CHECK 37: Department - Invalid characters (allow letters, umlauts, hyphens, apostrophes, spaces, slashes, dots, commas)
                WHEN TRIM(contact_pers_department) NOT LIKE_REGEXPR '^[\p{L}\s\-\x27,\.\/]*$' FLAG 'i'
                    AND TRIM(contact_pers_department) IS NOT NULL
                    AND TRIM(contact_pers_department) != ''
                    THEN '|contact_pers_department invalid characters'

                -- CHECK 38: Department - Excessive length (max 150 chars)
                WHEN LENGTH(TRIM(contact_pers_department)) > 150
                    AND TRIM(contact_pers_department) IS NOT NULL
                    THEN '|contact_pers_department too long'

                -- CHECK 39: Department - Placeholder/invalid patterns
                WHEN TRIM(contact_pers_department) LIKE_REGEXPR
                    '([[:<:]]|^)(test|keine angabe|no department|nodepartment|not defined|undefined|n\.a\.|na|unknown|unbekannt|placeholder|xxx|yyy|zzz|tbd|to be defined)([[:>:]]|$)'
                    FLAG 'i'
                    AND TRIM(contact_pers_department) IS NOT NULL
                    AND TRIM(contact_pers_department) != ''
                    THEN '|contact_pers_department invalid pattern'

                -- CHECK 40: Department - Minimum content (when provided, must be at least 2 characters)
                WHEN LENGTH(TRIM(contact_pers_department)) = 1
                    AND TRIM(contact_pers_department) IS NOT NULL
                    THEN '|contact_pers_department too short'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 41: Creation Date - Completeness
                WHEN contact_pers_creation_date IS NULL
                    THEN '|contact_pers_creation_date missing'

                -- CHECK 42: Creation Date - Future date check
                WHEN contact_pers_creation_date > CURRENT_DATE
                    THEN '|contact_pers_creation_date in future'

                -- CHECK 43: Creation Date - Not too old (before 1990-01-01)
                WHEN contact_pers_creation_date < CAST('1990-01-01' AS DATE)
                    THEN '|contact_pers_creation_date too old'

                -- CHECK 44: Creation Date - Logical consistency with change_date
                WHEN contact_pers_creation_date > contact_pers_change_date
                    AND contact_pers_change_date IS NOT NULL
                    THEN '|contact_pers_creation_date after change_date'

                -- CHECK 45: Creation Date - Data type validation (attempt to catch format issues)
                WHEN CAST(contact_pers_creation_date AS VARCHAR(10)) NOT LIKE_REGEXPR '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
                    THEN '|contact_pers_creation_date invalid format'

                ELSE ''
            END
            ||
            CASE
                -- CHECK 46: Change Date - Completeness
                WHEN contact_pers_change_date IS NULL
                    THEN '|contact_pers_change_date missing'

                -- CHECK 47: Change Date - Future date check
                WHEN contact_pers_change_date > CURRENT_DATE
                    THEN '|contact_pers_change_date in future'

                -- CHECK 48: Change Date - Not too old (before 1990-01-01)
                WHEN contact_pers_change_date < CAST('1990-01-01' AS DATE)
                    THEN '|contact_pers_change_date too old'

                -- CHECK 49: Change Date - Logical consistency with creation_date
                WHEN contact_pers_change_date < contact_pers_creation_date
                    AND contact_pers_creation_date IS NOT NULL
                    THEN '|contact_pers_change_date before creation_date'

                -- CHECK 50: Change Date - Data type validation (attempt to catch format issues)
                WHEN CAST(contact_pers_change_date AS VARCHAR(10)) NOT LIKE_REGEXPR '[0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]'
                    THEN '|contact_pers_change_date invalid format'

                ELSE ''
            END
        ) AS DEFICIENCY_DESCRIPTION
    FROM
        joined
)

SELECT
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###TOPX###---
    'Supplier 02' AS RULENUMBER,
    'Supplier Contact Full Contactperson with Relevancy Check' AS RULENAME,
    DEFICIENCY_DESCRIPTION AS RULEDESCRIPTION,
    LENGTH(
        REPLACE_REGEXPR('[^\\|]' IN DEFICIENCY_DESCRIPTION WITH '')
    ) AS ERROREVALUATION,
    'S_Ansprech' AS AREA,
    'Ansprech' AS RULEFIELD,
    REPLACE_REGEXPR('[\.]' IN CAST(contact_pers_account AS NVARCHAR(256)) WITH '') AS IDENTIFIER,
    FULLNAME_T AS DESCRIPTION,
    FULL_T AS DESCRIPTION2,
    'S_Ansprech' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY AS COMPANY,
    'Lieferant' AS FIELDNAME,
    'paSystem' AS PERSON,
    CASE
        WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check' ELSE 'ok'
    END AS STATUS
FROM
    checks
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###FILTER###---
