WITH cust_src AS
        (
                SELECT DISTINCT
                        ADDRESS_NAME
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
                        , TRIM(COALESCE(ADDRESS_NAME,'') || ' ' || COALESCE(ADDRESS_NAME2,'') || ' ' || COALESCE(ADDRESS_NAME3,'')) AS name_norm
                        ,REPLACE_REGEXPR('\s+' IN ( TRIM(COALESCE(ADDRESS_STREET,'')) ||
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
                        , TRIM(CAST(COMPANY AS NVARCHAR(256)))                                                    AS COMPANY
                        , TRIM(CAST(CUSTOMER_I_D AS NVARCHAR(256)))                                               AS CUSTOMER_I_D
                FROM
                        $schema.$table
                WHERE
                        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'CUSTOMER' )
        , proc_src AS
        (
                SELECT DISTINCT
                        TRIM(CAST(COMPANY AS NVARCHAR(256)))        AS COMPANY
                        , TRIM(CAST(CUSTOMER_I_D AS NVARCHAR(256))) AS CUSTOMER_I_D
                FROM
                        $schema."pa_export"
                WHERE
                        CUSTOMER_I_D IS NOT NULL )
        , joined as
        (
                SELECT
                        c.*
                        ,
                        CASE
                        WHEN
                                p.CUSTOMER_I_D IS NOT NULL
                        THEN
                                'ok'
                        ELSE
                                'check'
                        END AS presence
                FROM
                        cust_src c
                LEFT JOIN
                        proc_src p
                ON
                        c.COMPANY      = p.COMPANY
                AND     c.CUSTOMER_I_D = p.CUSTOMER_I_D)
SELECT
        '8'                     AS RULENUMBER
        , 'Customer Relevancy' AS RULENAME
        ,
        CASE
        WHEN
                presence ='check'
        THEN
                'Customer not in Business Processes'
        ELSE
                ''
        END                          AS DEFICIENCY_DESCRIPTION
        , '100'     AS ERRORVALIDATION
        , 'S_Kunde'                  AS AREA
        , 'Kunde'                    AS RULEFIELD
        , CUSTOMER_I_D AS IDENTIFIER
        , name_norm             AS DESCRIPTION
        , addr_display                 AS DESCRIPTION2
        , 'Customer'                 AS CATEGORY
        , CURRENT_DATE               AS ANALYSISDATE
        , TO_VARCHAR(COMPANY)      AS COMPANY
        , 'Kunde'                    AS FIELDNAME
        , presence AS STATUS
FROM
        JOINED
