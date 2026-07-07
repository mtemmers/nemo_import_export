-- Data Quality Rule Set: Uniqueness checks for Customers (SAP HANA)
WITH src AS
        (
                SELECT
                        ADDRESS_I_D
                        , CUSTOMER_I_D
                        , MASTER_DATA_SUB_TYPE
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
                        , CUSTOMER_INDUSTRY
                        , CUSTOMER_CREDIT_TERMS_DESC
                        , CUSTOMER_PAYMENT_METHOD
                        , CUSTOMER_PRICE_GROUP
                        , CUSTOMER_CHANGE_DATE
                        , CUSTOMER_CHANGE_USER
                        , CUSTOMER_CREATION_DATE
                        , CUSTOMER_CREATION_USER
                FROM
                        $schema.$table
                WHERE
                        UPPER(MASTER_DATA_SUB_TYPE) = 'CUSTOMER' )
        , base AS
        (
                SELECT
                        s.*
                        , TRIM(COALESCE(ADDRESS_NAME,'')) ||
                        CASE
                        WHEN
                                TRIM(COALESCE(ADDRESS_NAME2,'')) <> ''
                        THEN
                                ' ' || TRIM(ADDRESS_NAME2)
                        ELSE
                                ''
                        END ||
                        CASE
                        WHEN
                                TRIM(COALESCE(ADDRESS_NAME3,'')) <> ''
                        THEN
                                ' ' || TRIM(ADDRESS_NAME3)
                        ELSE
                                ''
                        END ||
                        CASE
                        WHEN
                                TRIM(COALESCE(ADDRESS_STREET,'')) <> ''
                        THEN
                                ', ' || TRIM(ADDRESS_STREET)
                        ELSE
                                ''
                        END ||
                        CASE
                        WHEN
                                TRIM(COALESCE(TO_VARCHAR(ADDRESS_STREET_NO),'')) <> ''
                        THEN
                                ' ' || TRIM(TO_VARCHAR(ADDRESS_STREET_NO))
                        ELSE
                                ''
                        END ||
                        CASE
                        WHEN
                                TRIM(COALESCE(TO_VARCHAR(ADDRESS_Z_I_P_CODE),'')) <> ''
                        THEN
                                ', ' || TRIM(TO_VARCHAR(ADDRESS_Z_I_P_CODE))
                        ELSE
                                ''
                        END ||
                        CASE
                        WHEN
                                TRIM(COALESCE(ADDRESS_CITY,'')) <> ''
                        THEN
                                ' ' || TRIM(ADDRESS_CITY)
                        ELSE
                                ''
                        END ||
                        CASE
                        WHEN
                                TRIM(COALESCE(ADDRESS_COUNTRY,'')) <> ''
                        THEN
                                ', ' || TRIM(ADDRESS_COUNTRY)
                        ELSE
                                ''
                        END                                                                                                                                                               AS addr_display
                        , UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(ADDRESS_NAME,'') || ' ' || COALESCE(ADDRESS_NAME2,'') || ' ' || COALESCE(ADDRESS_NAME3,''))) WITH '')) AS name_norm
                        , UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(ADDRESS_STREET,''))) WITH ''))                                                                         AS street_norm
                        , REPLACE_REGEXPR('[^0-9]' IN TRIM(TO_VARCHAR(ADDRESS_STREET_NO)) WITH '')                                                                                        AS street_no_norm
                        , REPLACE_REGEXPR('[^0-9]' IN TRIM(TO_VARCHAR(ADDRESS_Z_I_P_CODE)) WITH '')                                                                                       AS zip_norm
                        , UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(ADDRESS_CITY,''))) WITH ''))                                                                           AS city_norm
                        , UPPER(TRIM(COALESCE(ADDRESS_COUNTRY,'')))                                                                                                                       AS country_norm
                FROM
                        src s )
        , keys_u AS
        (
                SELECT
                        COMPANY
                        , CUSTOMER_I_D
                        , addr_display
                        , country_norm
                        , zip_norm
                        , city_norm
                        , street_norm
                        , street_no_norm
                        , name_norm
                        , country_norm || '|' || zip_norm || '|' || city_norm || '|' || street_norm || '|' || street_no_norm || '|' || name_norm AS key_norm
                FROM
                        base )
        , clusters AS
        (
                SELECT
                        COMPANY
                        , key_norm
                        , COUNT(*)                     AS cnt_rows
                        , COUNT(DISTINCT CUSTOMER_I_D) AS cnt_ids
                        ,
                        CASE
                        WHEN
                                COUNT(*) > 1
                        THEN
                                'yes'
                        ELSE
                                'no'
                        END AS deficiency_description
                FROM
                        keys_u
                WHERE
                        key_norm <> ''
                GROUP BY
                        COMPANY
                        , key_norm
                HAVING
                        COUNT(DISTINCT CUSTOMER_I_D) > 1 )
SELECT
        '2'                     AS RULENUMBER
        , 'Customer Uniqueness' AS RULENAME
        ,
        CASE
        WHEN
                c.deficiency_description ='yes'
        THEN
                'Duplicate combination found: COMPANY=' || TO_VARCHAR(k.COMPANY) || ', KEY_NORM=' || k.key_norm || ', DEFICIENCY=' || c.deficiency_description
        ELSE
                ''
        END                          AS DEFICIENCY_DESCRIPTION
        , TO_VARCHAR(c.cnt_rows)     AS ERRORVALIDATION
        , 'S_Kunde'                  AS AREA
        , 'Kunde'                    AS RULEFIELD
        , TO_VARCHAR(k.CUSTOMER_I_D) AS IDENTIFIER
        , k.addr_display             AS DESCRIPTION
        , k.key_norm                 AS DESCRIPTION2
        , 'Customer'                 AS CATEGORY
        , CURRENT_DATE               AS ANALYSISDATE
        , TO_VARCHAR(k.COMPANY)      AS COMPANY
        , 'Kunde'                    AS FIELDNAME
        ,
        CASE
        WHEN
                c.deficiency_description ='yes'
        THEN
                'check'
        else
                'ok'
        END AS STATUS
FROM
        keys_u k
LEFT JOIN
        clusters c
ON
        k.COMPANY  = c.COMPANY
AND     k.key_norm = c.key_norm
