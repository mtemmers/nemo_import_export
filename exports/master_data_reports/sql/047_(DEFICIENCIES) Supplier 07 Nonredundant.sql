-- Data Quality Rule Set: Nonredundant checks for Customers (SAP HANA)
WITH T1 AS
(
    SELECT
          SUPPLIER_I_D
        , ADDRESS_I_D
        , COMPANY
        , ADDRESS_NAME
        , ADDRESS_NAME2
        , ADDRESS_NAME3
        , ADDRESS_STREET
        , ADDRESS_STREET_NO
        , ADDRESS_Z_I_P_CODE
        , ADDRESS_CITY
        , ADDRESS_COUNTRY
        , ADDRESS_TELEPHONE
        , ADDRESS_E_MAIL
        , ADDRESS_SEARCH_TERM
        , ADDRESS_U_R_L
    FROM
        $schema.$table
    WHERE
        MASTER_DATA_SUB_TYPE LIKE_REGEXPR '^SUPPLIER$' FLAG 'i'
)
, base AS
(
    SELECT
          *
        , TRIM(ADDRESS_NAME || ' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3) AS full_name
        -- Anzeigeadresse bauen (und Mehrfachspaces bereinigen)
        , REPLACE_REGEXPR('\s+' IN
              TRIM(ADDRESS_NAME || ' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3)
              || ', ' || TRIM(ADDRESS_STREET)
              || CASE WHEN TRIM(ADDRESS_STREET_NO) <> '' THEN ' ' || TRIM(ADDRESS_STREET_NO) ELSE '' END
              || ', ' || TRIM(ADDRESS_Z_I_P_CODE)
              || CASE WHEN TRIM(ADDRESS_CITY) <> '' THEN ' ' || TRIM(ADDRESS_CITY) ELSE '' END
              || ', ' || TRIM(ADDRESS_COUNTRY)
          WITH ' ') AS addr_display

        -- Normalisieren: trim + upper + nur Buchstaben/Zahlen behalten
        , UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(ADDRESS_NAME || ' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3)) WITH '')) AS name_norm
        , UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(ADDRESS_STREET)) WITH ''))                                               AS street_norm
        , REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(ADDRESS_STREET_NO)) WITH '')                                                   AS street_no_norm
        , REPLACE_REGEXPR('[^0-9]'    IN TRIM(ADDRESS_Z_I_P_CODE) WITH '')                                                         AS zip_norm
        , UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(ADDRESS_CITY)) WITH ''))                                                 AS city_norm
        , UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(ADDRESS_COUNTRY))WITH ''))                                               AS country_norm
    FROM
        T1
)
, pairs AS
(
    SELECT
          a.SUPPLIER_I_D   AS SUPPLIER_a
        , a.addr_display   AS address_a
        , b.SUPPLIER_I_D   AS SUPPLIER_b
        , b.addr_display   AS address_b
        , a.name_norm
        , b.name_norm      AS name_norm_b
        , a.street_norm
        , b.street_norm    AS street_norm_b
        , a.city_norm
        , b.city_norm      AS city_norm_b
    FROM
        base a
    JOIN
        base b
      ON a.SUPPLIER_I_D   < b.SUPPLIER_I_D
     AND a.country_norm   = b.country_norm
     AND a.zip_norm       = b.zip_norm
     AND a.street_no_norm = b.street_no_norm
)
, scored AS
(
    SELECT
          SUPPLIER_a
        , address_a
        , SUPPLIER_b
        , address_b
        , CASE WHEN name_norm   = name_norm_b   THEN 1.0 ELSE 0.0 END AS s_name
        , CASE WHEN street_norm = street_norm_b THEN 1.0 ELSE 0.0 END AS s_street
        , CASE WHEN city_norm   = city_norm_b   THEN 1.0 ELSE 0.0 END AS s_city
    FROM
        pairs
)
SELECT
	 '2'                                                   AS RULENUMBER
        , 'SUPPLIER Nonredundant'                               AS RULENAME
        , ''                               AS RULEDESCRIPTION
        , ROUND(0.50*s_name + 0.35*s_street + 0.15*s_city, 4) AS ERRORVALIDATION
        , 'S_Kunde'                                           AS AREA
        , 'Kunde'                                             AS RULEFIELD
        , SUPPLIER_a                                          AS IDENTIFIER
        , address_a                                           AS DESCRIPTION
        , SUPPLIER_b || ' - ' || address_b                    AS DESCRIPTION2
        , 'SUPPLIER'                                          AS CATEGORY
        , CURRENT_DATE                                        AS ANALYSISDATE
        , 'COMPANY'
        , 'Kunde' AS FIELDNAME
        -- Nachfolgenden Block ausblenden fuer paDQM
        ,
        (CASE
        WHEN
                (0.50*s_name + 0.35*s_street + 0.15*s_city) >= 0.80
        THEN
                'check'
        ELSE
                'ok'
        END) AS STATUS
FROM
    scored
