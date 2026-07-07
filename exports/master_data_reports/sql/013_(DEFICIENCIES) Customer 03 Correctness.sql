WITH SRC AS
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
                        , CUSTOMER_CREATION_DATE
                FROM
                        $schema.$table
                WHERE
                        MASTER_DATA_SUB_TYPE LIKE_REGEXPR '^CUSTOMER$' FLAG 'i' )
        , BASE AS
        (
                SELECT
                        *
                        , TRIM(COALESCE(ADDRESS_NAME, ''))                                                                                                               AS NAME1_T
                        , TRIM(COALESCE(ADDRESS_NAME2, ''))                                                                                                              AS NAME2_T
                        , TRIM(COALESCE(ADDRESS_NAME3, ''))                                                                                                              AS NAME3_T
                        , TRIM(COALESCE(ADDRESS_STREET, ''))                                                                                                             AS STREET_T
                        , TRIM(COALESCE(TO_VARCHAR(ADDRESS_STREET_NO), ''))                                                                                              AS STREET_NO_T
                        , TRIM(COALESCE(TO_VARCHAR(ADDRESS_Z_I_P_CODE), ''))                                                                                             AS ZIP_T
                        , TRIM(COALESCE(ADDRESS_CITY, ''))                                                                                                               AS CITY_T
                        , UPPER(TRIM(COALESCE(ADDRESS_COUNTRY, '')))                                                                                                     AS COUNTRY_T
                        , TRIM(COALESCE(TO_VARCHAR(ADDRESS_TELEPHONE), ''))                                                                                              AS TEL_T
                        , TRIM(COALESCE(ADDRESS_E_MAIL, ''))                                                                                                             AS EMAIL_T
                        , TRIM(COALESCE(ADDRESS_SEARCH_TERM, ''))                                                                                                        AS SEARCH_T
                        , TRIM(COALESCE(ADDRESS_U_R_L, ''))                                                                                                              AS URL_T
                        , TRIM(COALESCE(TO_VARCHAR(CUSTOMER_I_D), ''))                                                                                                   AS CUSTID_T
                        , TRIM(COALESCE(TO_VARCHAR(ADDRESS_I_D), ''))                                                                                                    AS ADDRID_T
                        , UPPER(TRIM(COALESCE(MASTER_DATA_SUB_TYPE, '')))                                                                                                AS SUBTYPE_T
                        , TRIM(COALESCE(TO_VARCHAR(COMPANY), ''))                                                                                                        AS COMPANY_T
                        , REPLACE_REGEXPR('[^0-9]'  IN TRIM(COALESCE(TO_VARCHAR(ADDRESS_Z_I_P_CODE),'')) WITH '')                                                         AS ZIP_DIGITS
                        , REPLACE_REGEXPR('[^0-9+]' IN TRIM(COALESCE(TO_VARCHAR(ADDRESS_TELEPHONE),'')) WITH '')                                                          AS TEL_NUM
                        , LOWER(TRIM(COALESCE(ADDRESS_E_MAIL,'')))                                                                                                        AS EMAIL_L
                        , REPLACE_REGEXPR('\\s+' IN TRIM( COALESCE(ADDRESS_NAME,'') || ' ' || COALESCE(ADDRESS_NAME2,'') || ' ' || COALESCE(ADDRESS_NAME3,'') ) WITH ' ') AS FULLNAME_T
                FROM
                        SRC )
        , DQ AS
        (
                SELECT
                        COMPANY
                        , CUSTOMER_I_D
                        , ADDRESS_I_D
                        , (
                                CASE
                                WHEN
                                        NOT (
                                                CUSTID_T <> ''
                                                AND CUSTID_T LIKE_REGEXPR '^[A-Za-z0-9_-]+$')
                                THEN
                                        '|CUSTOMER_I_D invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                ADDRID_T <> ''
                                                AND ADDRID_T LIKE_REGEXPR '^[A-Za-z0-9_-]+$')
                                THEN
                                        '|ADDRESS_I_D invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                SUBTYPE_T <> ''
                                                AND SUBTYPE_T LIKE_REGEXPR '^[A-Z]+$')
                                THEN
                                        '|MASTER_DATA_SUB_TYPE invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                COMPANY_T <> ''
                                                AND COMPANY_T LIKE_REGEXPR '^[A-Za-z0-9_-]+$')
                                THEN
                                        '|COMPANY invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                (
                                                        NAME1_T    <> ''
                                                        OR NAME2_T <> ''
                                                        OR NAME3_T <> '')
                                                AND FULLNAME_T LIKE_REGEXPR '^[0-9\p{L}\s\-&\.,/()]+'
                                                AND FULLNAME_T NOT LIKE_REGEXPR '(?i)(test|n\.?/?a\.?|nicht aktiv|gesperrt)')
                                THEN
                                        '|NAME invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                STREET_T <> ''
                                                AND STREET_T LIKE_REGEXPR '.*\p{L}.*')
                                THEN
                                        '|STREET invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                STREET_NO_T <> ''
                                                AND STREET_NO_T LIKE_REGEXPR '^\p{N}+([A-Za-z])?$')
                                THEN
                                        '|STREET_NO invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                ZIP_T <> ''
                                                AND ZIP_DIGITS LIKE_REGEXPR '^\d{3,10}$')
                                THEN
                                        '|ZIP invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                CITY_T <> ''
                                                AND CITY_T LIKE_REGEXPR '.*\p{L}.*')
                                THEN
                                        '|CITY invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                COUNTRY_T <> ''
                                                AND COUNTRY_T LIKE_REGEXPR '^[A-Z]{2}$')
                                THEN
                                        '|COUNTRY invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                TEL_T <> ''
                                                AND TEL_NUM LIKE_REGEXPR '^\+?[1-9][0-9]{5,14}$')
                                THEN
                                        '|TELEPHONE invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                EMAIL_T <> ''
                                                AND EMAIL_T LIKE_REGEXPR '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' FLAG 'i')
                                THEN
                                        '|EMAIL invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                SEARCH_T <> ''
                                                AND SEARCH_T LIKE_REGEXPR '^[0-9\p{L}\s-]+$' FLAG 'i')
                                THEN
                                        '|SEARCHTERM invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                URL_T <> ''
                                                AND URL_T LIKE_REGEXPR '^(https?://)[^\s]+$')
                                THEN
                                        '|URL invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                CUSTOMER_CREATION_DATE IS NOT NULL
                                                AND CUSTOMER_CREATION_DATE <= CURRENT_DATE)
                                THEN
                                        '|CREATION_DATE invalid'
                                ELSE
                                        ''
                                END ||
                                CASE
                                WHEN
                                        NOT (
                                                CUSTOMER_CHANGE_DATE IS NOT NULL
                                                AND CUSTOMER_CHANGE_DATE <= CURRENT_DATE
                                                AND (
                                                        CUSTOMER_CREATION_DATE IS NULL
                                                        OR CUSTOMER_CHANGE_DATE >= CUSTOMER_CREATION_DATE))
                                THEN
                                        '|CHANGE_DATE invalid'
                                ELSE
                                        ''
                                END ) AS DEFICIENCY_DESCRIPTION
                        , CUSTOMER_CHANGE_DATE
                        , CUSTOMER_CREATION_DATE
                        , ADDRESS_NAME
                        , ADDRESS_NAME2
                        , ADDRESS_NAME3
                FROM
                        BASE )
SELECT
        '3'                                                                                                                                     AS RULENUMBER
        , 'Customer Correctness - Last change: ' || TO_VARCHAR(CUSTOMER_CHANGE_DATE) || ' - Createdate: ' || TO_VARCHAR(CUSTOMER_CREATION_DATE) AS RULENAME
        , DEFICIENCY_DESCRIPTION                                                                                                                AS RULEDESCRIPTION
        , LENGTH(REPLACE_REGEXPR ('[^\|]' IN DEFICIENCY_DESCRIPTION WITH ''))                                                                   AS ERRORVALIDATION
        , 'S_Kunde'                                                                                                                             AS AREA
        , 'Kunde'                                                                                                                               AS RULEFIELD
        , CUSTOMER_I_D                                                                                                                          AS IDENTIFIER
        , TRIM(ADDRESS_NAME ||' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3)                                                                     AS DESCRIPTION
        , ''                                                                                                                                    AS DESCRIPTION2
        , 'Customer'                                                                                                                            AS CATEGORY
        , CURRENT_DATE                                                                                                                          AS ANALYSISDATE
        , COMPANY
        , 'Kunde' AS FIELDNAME
        ,
        CASE
        WHEN
                DEFICIENCY_DESCRIPTION <> ''
        THEN
                'check'
        ELSE
                'ok'
        END AS STATUS
FROM
        DQ
