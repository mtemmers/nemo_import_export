-- Display Name:    (DEFICIENCIES) Supplier Completeness
-- Tenant:          TEMPLATE
-- Description:     Check all address values for (Supplier)
-- Version:         1.1
-- Date:            2025-08-18
WITH T1 AS (
    SELECT
        COMPANY,
        ADDRESS_I_D,
        SUPPLIER_I_D,
        MASTER_DATA_SUB_TYPE,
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
        SUPPLIER_CHANGE_DATE,
        SUPPLIER_CREATION_DATE,
        SUPPLIER_INDUSTRY
    FROM
        $schema.$table
    WHERE
        MASTER_DATA_SUB_TYPE LIKE_REGEXPR '^SUPPLIER$' FLAG 'i'
),
T2 AS (
    SELECT
        *,
        (
            -- ####################################################################################
            -- NAME 1–3 als Gesamtheit
            -- ####################################################################################
            CASE
              WHEN TRIM(
                     COALESCE(ADDRESS_NAME,'') ||
                     COALESCE(ADDRESS_NAME2,'') ||
                     COALESCE(ADDRESS_NAME3,'')
                   ) = ''
              THEN '|ADDRESS_NAME(1-3) empty'
              ELSE ''
            END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_STREET) = '' OR ADDRESS_STREET IS NULL
                 THEN '|ADDRESS_STREET empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_STREET_NO) = '' OR ADDRESS_STREET_NO IS NULL
                 THEN '|ADDRESS_STREET_NO empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_Z_I_P_CODE) = '' OR ADDRESS_Z_I_P_CODE IS NULL
                 THEN '|ADDRESS_Z_I_P_CODE empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_CITY) = '' OR ADDRESS_CITY IS NULL
                 THEN '|ADDRESS_CITY empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_COUNTRY) = '' OR ADDRESS_COUNTRY IS NULL
                 THEN '|ADDRESS_COUNTRY empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)) = '' OR ADDRESS_TELEPHONE IS NULL
                 THEN '|ADDRESS_TELEPHONE empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_E_MAIL) = '' OR ADDRESS_E_MAIL IS NULL
                 THEN '|ADDRESS_E_MAIL empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_SEARCH_TERM) = '' OR ADDRESS_SEARCH_TERM IS NULL
                 THEN '|ADDRESS_SEARCH_TERM empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(ADDRESS_U_R_L) = '' OR ADDRESS_U_R_L IS NULL
                 THEN '|ADDRESS_U_R_L empty' ELSE '' END
        )
        ||
        (
            CASE WHEN TRIM(SUPPLIER_INDUSTRY) = '' OR SUPPLIER_INDUSTRY IS NULL
                 THEN '|SUPPLIER_INDUSTRY empty' ELSE '' END
        ) AS DEFICIENCY_DESCRIPTION
    FROM T1
)
SELECT
    '1' AS RULENUMBER,
    'Supplier Completeness - Last change: ' || TO_VARCHAR(SUPPLIER_CHANGE_DATE) ||
        ' - Createdate: ' || TO_VARCHAR(SUPPLIER_CREATION_DATE) AS RULENAME,
    DEFICIENCY_DESCRIPTION AS RULEDESCRIPTION,
    LENGTH(REPLACE_REGEXPR('[^\\|]' IN DEFICIENCY_DESCRIPTION WITH '')) AS ERRORVALIDATION,
    'S_Lieferant' AS AREA,
    'Lieferant'   AS RULEFIELD,
    SUPPLIER_I_D  AS IDENTIFIER,
    TRIM(ADDRESS_NAME || ' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3) AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Supplier' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Lieferant' AS FIELDNAME,
    CASE WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check' ELSE 'ok' END AS STATUS
FROM T2
