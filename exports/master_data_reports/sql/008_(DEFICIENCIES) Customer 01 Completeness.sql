WITH T1 AS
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
                     , ADDRESS_E_MAIL -- Inaktiv
                     , ADDRESS_SEARCH_TERM -- Inaktiv
                     , ADDRESS_U_R_L -- Inaktiv
                     , CUSTOMER_INDUSTRY
                     , CUSTOMER_CREDIT_TERMS_DESC
                     , CUSTOMER_PAYMENT_METHOD
                     , CUSTOMER_PRICE_GROUP
                     , CUSTOMER_SEARCH_TERM
                     , CUSTOMER_CHANGE_DATE
                     , CUSTOMER_CREATION_DATE
             FROM
                     $schema.$table
             WHERE
                     MASTER_DATA_SUB_TYPE LIKE_REGEXPR '^CUSTOMER$' FLAG 'i' )
     , T2 AS
     (
             SELECT
                     *
                     , (
                             -- ####################################################################################
                             -- NAME 1–3 als Gesamtheit
                             -- ####################################################################################
                             CASE
                             WHEN
                                     TRIM( COALESCE(ADDRESS_NAME,'') || COALESCE(ADDRESS_NAME2,'') || COALESCE(ADDRESS_NAME3,'') ) = ''
                             THEN
                                     '|ADDRESS_NAME(1-3) empty'
                             ELSE
                                     ''
                             END ) || (
                             -- ####################################################################################
                             -- STREET
                             -- ####################################################################################
                             CASE
                             WHEN
                                     TRIM(ADDRESS_STREET) = ''
                                     OR ADDRESS_STREET IS NULL
                             THEN
                                     '|ADDRESS_STREET empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(ADDRESS_STREET_NO) = ''
                                     OR ADDRESS_STREET_NO IS NULL
                             THEN
                                     '|ADDRESS_STREET_NO empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(ADDRESS_Z_I_P_CODE) = ''
                                     OR ADDRESS_Z_I_P_CODE IS NULL
                             THEN
                                     '|ADDRESS_Z_I_P_CODE empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(ADDRESS_CITY) = ''
                                     OR ADDRESS_CITY IS NULL
                             THEN
                                     '|ADDRESS_CITY empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(ADDRESS_COUNTRY) = ''
                                     OR ADDRESS_COUNTRY IS NULL
                             THEN
                                     '|ADDRESS_COUNTRY empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)) = ''
                                     OR ADDRESS_TELEPHONE IS NULL
                             THEN
                                     '|ADDRESS_TELEPHONE empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(ADDRESS_E_MAIL) = ''
                                     OR ADDRESS_E_MAIL IS NULL
                             THEN

									 '' --'|ADDRESS_E_MAIL empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(ADDRESS_SEARCH_TERM) = ''
                                     OR ADDRESS_SEARCH_TERM IS NULL
                             THEN
                                     '' --'|ADDRESS_SEARCH_TERM empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(ADDRESS_U_R_L) = ''
                                     OR ADDRESS_U_R_L IS NULL
                             THEN
                                     '' --'|ADDRESS_U_R_L empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(CUSTOMER_INDUSTRY) = ''
                                     OR CUSTOMER_INDUSTRY IS NULL
                             THEN
                                     '|CUSTOMER_INDUSTRY empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(CUSTOMER_CREDIT_TERMS_DESC) = ''
                                     OR CUSTOMER_CREDIT_TERMS_DESC IS NULL
                             THEN
                                     '|CUSTOMER_CREDIT_TERMS_DESC empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(CUSTOMER_PAYMENT_METHOD) = ''
                                     OR CUSTOMER_PAYMENT_METHOD IS NULL
                             THEN
                                     '|CUSTOMER_PAYMENT_METHOD empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(CUSTOMER_PRICE_GROUP) = ''
                                     OR CUSTOMER_PRICE_GROUP IS NULL
                             THEN
                                     '|CUSTOMER_PRICE_GROUP empty'
                             ELSE
                                     ''
                             END ) || (
                             CASE
                             WHEN
                                     TRIM(CUSTOMER_SEARCH_TERM) = ''
                                     OR CUSTOMER_SEARCH_TERM IS NULL
                             THEN
                                     '|CUSTOMER_SEARCH_TERM empty'
                             ELSE
                                     ''
                             END ) AS DEFICIENCY_DESCRIPTION
             FROM
                     T1 )
SELECT
        '1'                                                                                                                                      AS RULENUMBER
        , 'Customer Completeness - Last change: ' || TO_VARCHAR(CUSTOMER_CHANGE_DATE) || ' - Createdate: ' || TO_VARCHAR(CUSTOMER_CREATION_DATE) AS RULENAME
        , DEFICIENCY_DESCRIPTION                                                                                                                 AS RULEDESCRIPTION
        , LENGTH(REPLACE_REGEXPR('[^\\|]' IN DEFICIENCY_DESCRIPTION WITH ''))                                                                    AS ERRORVALIDATION
        , 'S_Kunde'                                                                                                                              AS AREA
        , 'Kunde'                                                                                                                                AS RULEFIELD
        , CUSTOMER_I_D                                                                                                                           AS IDENTIFIER
        , TRIM(ADDRESS_NAME || ' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3)                                                                     AS DESCRIPTION
        , ''                                                                                                                                     AS DESCRIPTION2
        , 'Customer'                                                                                                                             AS CATEGORY
        , CURRENT_DATE                                                                                                                           AS ANALYSISDATE
        , COMPANY
        , 'Kunde'                                                                                                                                AS FIELDNAME
        ,
        CASE
        WHEN
                DEFICIENCY_DESCRIPTION != ''
        THEN
                'check'
        ELSE
                'ok'
        END                                                                                                                                      AS STATUS
FROM
        T2
