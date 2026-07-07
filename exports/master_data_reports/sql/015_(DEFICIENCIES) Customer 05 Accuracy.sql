-- Data Quality Rule Set: Accuracy checks for Customers (SAP HANA)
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
                        ,
                        /* Normalized helpers */
                        COALESCE(TRIM(ADDRESS_NAME), '')                 AS name1_t
                        , COALESCE(TRIM(ADDRESS_NAME2), '')              AS name2_t
                        , COALESCE(TRIM(ADDRESS_NAME3), '')              AS name3_t
                        , COALESCE(TRIM(ADDRESS_STREET), '')             AS street_t
                        , COALESCE(TRIM(ADDRESS_STREET_NO), '')          AS street_no_t
                        , COALESCE(TRIM(ADDRESS_Z_I_P_CODE),'')          AS zip_t
                        , COALESCE(TRIM(ADDRESS_CITY), '')               AS city_t
                        , COALESCE(TRIM(ADDRESS_COUNTRY), '')            AS country_t
                        , COALESCE(TRIM(ADDRESS_E_MAIL), '')             AS email_t
                        , COALESCE(TRIM(ADDRESS_SEARCH_TERM),'')         AS search_t
                        , COALESCE(TRIM(ADDRESS_U_R_L), '')              AS url_t
                        , COALESCE(TRIM(CUSTOMER_INDUSTRY), '')          AS industry_t
                        , COALESCE(TRIM(CUSTOMER_CREDIT_TERMS_DESC), '') AS credit_t
                        , COALESCE(TRIM(CUSTOMER_PAYMENT_METHOD), '')    AS paym_t
                        , COALESCE(TRIM(CUSTOMER_PRICE_GROUP), '')       AS pgrp_t
                        , CUSTOMER_CHANGE_DATE                           AS chg_dt
                        , COALESCE(TRIM(CUSTOMER_CHANGE_USER), '')       AS chg_user_t
                        , CUSTOMER_CREATION_DATE                         AS crt_dt
                        , COALESCE(TRIM(CUSTOMER_CREATION_USER),'')      AS crt_user_t
                        ,
                        /* Derived */
                        REPLACE_REGEXPR('\\s+'     IN TRIM( COALESCE(ADDRESS_NAME,'') || ' ' || COALESCE(ADDRESS_NAME2,'') || ' ' || COALESCE(ADDRESS_NAME3,'') ) WITH ' ') AS name_full
                        , REPLACE_REGEXPR('[^0-9]' IN TO_VARCHAR(ADDRESS_TELEPHONE) WITH '')                                                                                AS tel_digits
                        , REPLACE_REGEXPR('\\s+'   IN ( TRIM(COALESCE(ADDRESS_NAME,'')) ||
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
                                                      END || ', ' || TRIM(COALESCE(ADDRESS_STREET,'')) ||
                                                      CASE
                                                      WHEN
                                                              TRIM(COALESCE(ADDRESS_STREET_NO,'')) <> ''
                                                      THEN
                                                              ' ' || TRIM(ADDRESS_STREET_NO)
                                                      ELSE
                                                              ''
                                                      END || ', ' || TRIM(COALESCE(ADDRESS_Z_I_P_CODE,'')) ||
                                                      CASE
                                                      WHEN
                                                              TRIM(COALESCE(ADDRESS_CITY,'')) <> ''
                                                      THEN
                                                              ' ' || TRIM(ADDRESS_CITY)
                                                      ELSE
                                                              ''
                                                      END || ', ' || TRIM(COALESCE(ADDRESS_COUNTRY,'')) ) WITH ' ') AS addr_display
                FROM
                        src s )
        , checks AS
        (
                SELECT
                        b.*
                        , (
                                /* NAME */
                                CASE
                                WHEN
                                        ( name1_t        <> ''
                                        AND ADDRESS_NAME <> name1_t)
                                        OR (
                                                name2_t           <> ''
                                                AND ADDRESS_NAME2 <> name2_t)
                                        OR (
                                                name3_t           <> ''
                                                AND ADDRESS_NAME3 <> name3_t)
                                THEN
                                        '|NAME with whitespaces'
                                WHEN
                                        NOT(
                                                name1_t     = ''
                                                AND name2_t = ''
                                                AND name3_t = '')
                                        AND (
                                                name1_t || name2_t || name3_t) NOT LIKE_REGEXPR '.*[[:alpha:]].*'
                                THEN
                                        '|NAME no letters'
                                ELSE
                                        ''
                                END ) || (
                                /* STREET */
                                CASE
                                WHEN
                                        street_t           <> ''
                                        AND ADDRESS_STREET <> street_t
                                THEN
                                        '|STREET with whitespaces'
                                WHEN
                                        street_t <> ''
                                        AND street_t NOT LIKE_REGEXPR '.*[[:alpha:]].*'
                                THEN
                                        '|STREET no letters'
                                ELSE
                                        ''
                                END ) || (
                                /* STREET_NO */
                                CASE
                                WHEN
                                        street_no_t           <> ''
                                        AND ADDRESS_STREET_NO <> street_no_t
                                THEN
                                        '|STREET_NO with whitespaces'
                                WHEN
                                        street_no_t <> ''
                                        AND street_no_t NOT LIKE_REGEXPR '^[[:digit:]]+$'
                                THEN
                                        '|STREET_NO no numbers'
                                ELSE
                                        ''
                                END ) || (
                                /* ZIP */
                                CASE
                                WHEN
                                        zip_t                  <> ''
                                        AND ADDRESS_Z_I_P_CODE <> zip_t
                                THEN
                                        '|ZIP with whitespaces'
                                WHEN
                                        zip_t <> ''
                                        AND zip_t NOT LIKE_REGEXPR '.*[[:digit:]].*'
                                THEN
                                        '|ZIP no digits'
                                ELSE
                                        ''
                                END ) || (
                                /* CITY */
                                CASE
                                WHEN
                                        city_t           <> ''
                                        AND ADDRESS_CITY <> city_t
                                THEN
                                        '|CITY with whitespaces'
                                WHEN
                                        city_t <> ''
                                        AND city_t NOT LIKE_REGEXPR '.*[[:alpha:]].*'
                                THEN
                                        '|CITY no letters'
                                ELSE
                                        ''
                                END ) || (
                                /* COUNTRY ISO-2 */
                                CASE
                                WHEN
                                        country_t           <> ''
                                        AND ADDRESS_COUNTRY <> country_t
                                THEN
                                        '|COUNTRY with whitespaces'
                                WHEN
                                        country_t <> ''
                                        AND UPPER(country_t) NOT LIKE_REGEXPR '^[A-Z]{2}$'
                                THEN
                                        '|COUNTRY code not correct'
                                ELSE
                                        ''
                                END ) || (
                                /* TELEPHONE */
                                CASE
                                WHEN
                                        COALESCE(TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)),'') <> ''
                                        AND TO_VARCHAR(ADDRESS_TELEPHONE)                <> TRIM(TO_VARCHAR(ADDRESS_TELEPHONE))
                                THEN
                                        '|TELEPHONE with whitespaces'
                                WHEN
                                        COALESCE(TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)),'') <> ''
                                        AND tel_digits                                   = ''
                                THEN
                                        '|TELEPHONE no numbers'
                                ELSE
                                        ''
                                END ) || (
                                /* EMAIL */
                                CASE
                                WHEN
                                        email_t            <> ''
                                        AND ADDRESS_E_MAIL <> email_t
                                THEN
                                        '|EMAIL with whitespaces'
                                WHEN
                                        email_t <> ''
                                        AND email_t NOT LIKE_REGEXPR '^[a-z0-9._%+-]+@[a-z0-9.-]+\\.[a-z]{2,}$' FLAG 'i'
                                THEN
                                        '|EMAIL incorrect pattern'
                                ELSE
                                        ''
                                END ) || (
                                /* SEARCH TERM */
                                CASE
                                WHEN
                                        search_t <> ''
                                        AND search_t NOT LIKE_REGEXPR '^[0-9[:alpha:]\\s\-]+$' FLAG 'i'
                                THEN
                                        '|SEARCHTERM incorrect pattern'
                                ELSE
                                        ''
                                END ) || (
                                /* URL */
                                CASE
                                WHEN
                                        url_t <> ''
                                        AND url_t NOT LIKE_REGEXPR '^(https?://)?([A-Za-z0-9-]+\\.)+[A-Za-z]{2,}([/?#].*)?$'
                                THEN
                                        '|URL incorrect pattern'
                                ELSE
                                        ''
                                END ) || (
                                /* Business fields (optional presence + whitespace) */
                                CASE
                                WHEN
                                        industry_t            <> ''
                                        AND CUSTOMER_INDUSTRY <> industry_t
                                THEN
                                        '|INDUSTRY with whitespaces'
                                ELSE
                                        ''
                                END ) || (
                                CASE
                                WHEN
                                        credit_t                       <> ''
                                        AND CUSTOMER_CREDIT_TERMS_DESC <> credit_t
                                THEN
                                        '|CREDIT_TERMS with whitespaces'
                                ELSE
                                        ''
                                END ) || (
                                CASE
                                WHEN
                                        paym_t                      <> ''
                                        AND CUSTOMER_PAYMENT_METHOD <> paym_t
                                THEN
                                        '|PAYMENT_METHOD with whitespaces'
                                ELSE
                                        ''
                                END ) || (
                                CASE
                                WHEN
                                        pgrp_t                   <> ''
                                        AND CUSTOMER_PRICE_GROUP <> pgrp_t
                                THEN
                                        '|PRICE_GROUP with whitespaces'
                                ELSE
                                        ''
                                END ) || (
                                /* Dates
                                & Users */
                                CASE
                                WHEN
                                        crt_dt IS NOT NULL
                                        AND crt_user_t = ''
                                THEN
                                        '|CREATION_USER empty'
                                ELSE
                                        ''
                                END ) || (
                                CASE
                                WHEN
                                        chg_dt IS NOT NULL
                                        AND chg_user_t = ''
                                THEN
                                        '|CHANGE_USER empty'
                                ELSE
                                        ''
                                END ) || (
                                CASE
                                WHEN
                                        chg_dt IS NOT NULL
                                        AND crt_dt IS NOT NULL
                                        AND chg_dt < crt_dt
                                THEN
                                        '|CHANGE_DATE before CREATE_DATE'
                                ELSE
                                        ''
                                END ) || (
                                CASE
                                WHEN
                                        (chg_dt IS NOT NULL
                                        AND chg_dt > CURRENT_DATE)
                                        OR (
                                                crt_dt IS NOT NULL
                                                AND crt_dt > CURRENT_DATE)
                                THEN
                                        '|DATE in future'
                                ELSE
                                        ''
                                END ) AS deficiency_description
                FROM
                        base b )
SELECT
        '5'                                                                                                        AS RULENUMBER
        , 'Customer Accuracy (' || LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH '')) || ' issues)' AS RULENAME
        , deficiency_description                                                                                   AS RULEDESCRIPTION
        , LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH ''))                                        AS ERRORVALIDATION
        , 'S_Kunde'                                                                                                AS AREA
        , 'Kunde'                                                                                                  AS RULEFIELD
        , CUSTOMER_I_D                                                                                             AS IDENTIFIER
        , addr_display                                                                                             AS DESCRIPTION
        , ''                                                                                                       AS DESCRIPTION2
        , 'Customer'                                                                                               AS CATEGORY
        , CURRENT_DATE                                                                                             AS ANALYSISDATE
        , COMPANY
        , 'Kunde' AS FIELDNAME
		, ( CASE WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check' ELSE 'ok' END) AS STATUS
FROM
        checks
