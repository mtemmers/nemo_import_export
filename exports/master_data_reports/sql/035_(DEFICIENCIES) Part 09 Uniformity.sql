-- Data Quality Rule Set: Variant Clustering & Suggestion for Part Information (SAP HANA)
-- Ziel: Clustering auf Teilebeschreibungen (part_desc1-4) und Suchbegriffe (part_search_term)
WITH src AS
        (
                SELECT
                        part_i_d
                        , part_group
                        , part_tariff_number
                        , part_storage_unit
                        , part_archived
                        , part_desc1
                        , part_desc2
                        , part_desc3
                        , part_desc4
                        , part_sort_desc
                        , part_search_term
                        , part_b_o_m_unit
                        , part_storage_weight
                        , part_weight_unit
                        , part_change_date
                        , part_change_user
                        , part_creation_date
                        , part_creation_user
                        , MASTER_DATA_SUB_TYPE
                FROM
                        $schema.$table
                WHERE
                        UPPER(MASTER_DATA_SUB_TYPE) = 'PART' )
        ,
        -- Basisspalten normalisieren
        base AS
        (
                SELECT
                        s.*
                        ,
                        -- Zusammengesetzte Beschreibung (erster nicht-leerer Wert aus desc1-4)
                        CASE
                        WHEN
                                part_desc1 IS NOT NULL
                                AND part_desc1 <> ''
                        THEN
                                TRIM(part_desc1)
                        WHEN
                                part_desc2 IS NOT NULL
                                AND part_desc2 <> ''
                        THEN
                                TRIM(part_desc2)
                        WHEN
                                part_desc3 IS NOT NULL
                                AND part_desc3 <> ''
                        THEN
                                TRIM(part_desc3)
                        WHEN
                                part_desc4 IS NOT NULL
                                AND part_desc4 <> ''
                        THEN
                                TRIM(part_desc4)
                        ELSE
                                ''
                        END                                   AS desc_t
                        , TRIM(COALESCE(part_search_term,'')) AS search_t
                        ,
                        -- Normalisierte Uppercase
                        REPLACE(REPLACE(REPLACE(REPLACE(UPPER(
                                CASE
                                WHEN
                                        part_desc1 IS NOT NULL
                                        AND part_desc1 <> ''
                                THEN
                                        TRIM(part_desc1)
                                WHEN
                                        part_desc2 IS NOT NULL
                                        AND part_desc2 <> ''
                                THEN
                                        TRIM(part_desc2)
                                WHEN
                                        part_desc3 IS NOT NULL
                                        AND part_desc3 <> ''
                                THEN
                                        TRIM(part_desc3)
                                WHEN
                                        part_desc4 IS NOT NULL
                                        AND part_desc4 <> ''
                                THEN
                                        TRIM(part_desc4)
                                ELSE
                                        ''
                                END ),'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS')                                                                 AS desc_upper
                        , REPLACE(REPLACE(REPLACE(REPLACE(UPPER(TRIM(COALESCE(part_search_term,''))), 'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS') AS search_upper
                FROM
                        src s )
        ,
        -- Nur A-Z0-9
        norm AS
        (
                SELECT
                        b.*
                        , REPLACE_REGEXPR('[^A-Z0-9]' IN b.desc_upper WITH '')   AS desc_norm
                        , REPLACE_REGEXPR('[^A-Z0-9]' IN b.search_upper WITH '') AS search_norm
                FROM
                        base b )
        , desc_counts AS
        (
                SELECT
                        desc_norm
                        , desc_t      AS original_value
                        , COUNT(*)    AS cnt
                        , MIN(desc_t) AS min_val
                FROM
                        norm
                WHERE
                        desc_t    <> ''
                AND     desc_norm <> ''
                GROUP BY
                        desc_norm
                        , desc_t )
        , desc_ranked AS
        (
                SELECT
                        *
                        , ROW_NUMBER() OVER
                                            (
                                                    PARTITION BY desc_norm
                                                    ORDER BY cnt DESC
                                                            , min_val ASC
                                            )
                        AS rnk
                FROM
                        desc_counts )
        , desc_suggestion AS
        (
                SELECT
                        desc_norm
                        , original_value AS suggested_value
                        , cnt            AS suggested_count
                FROM
                        desc_ranked
                WHERE
                        rnk = 1 )
        , search_counts AS
        (
                SELECT
                        search_norm
                        , search_t      AS original_value
                        , COUNT(*)      AS cnt
                        , MIN(search_t) AS min_val
                FROM
                        norm
                WHERE
                        search_t    <> ''
                AND     search_norm <> ''
                GROUP BY
                        search_norm
                        , search_t )
        , search_ranked AS
        (
                SELECT
                        *
                        , ROW_NUMBER() OVER
                                            (
                                                    PARTITION BY search_norm
                                                    ORDER BY cnt DESC
                                                            , min_val ASC
                                            )
                        AS rnk
                FROM
                        search_counts )
        , search_suggestion AS
        (
                SELECT
                        search_norm
                        , original_value AS suggested_value
                        , cnt            AS suggested_count
                FROM
                        search_ranked
                WHERE
                        rnk = 1 )
        , desc_violations AS
        (
                SELECT
                        'V_DESC'                                                                                                        AS RULENUMBER
                        ,'Variant Description Cluster'                                                                                  AS RULENAME
                        , 'Cluster='||n.desc_norm||' -> suggested="'||s.suggested_value||'" (freq='||TO_VARCHAR(s.suggested_count)||')' AS DEFICIENCY_DESCRIPTION
                        , '100'                                                                                                         AS ERRORVALIDATION
                        ,'S_Teil'                                                                                                       AS AREA
                        ,'Teil'                                                                                                         AS RULEFIELD
                        , TO_VARCHAR(n.part_i_d)                                                                                        AS IDENTIFIER
                        ,n.desc_t                                                                                                       AS DESCRIPTION
                        ,''                                                                                                             AS DESCRIPTION2
                        , 'Part'                                                                                                        AS CATEGORY
                        ,CURRENT_DATE                                                                                                   AS ANALYSISDATE
                        ,''                                                                                                             AS COMPANY
                        ,'Teilbeschreibung'                                                                                             AS FIELDNAME
                FROM
                        norm n
                JOIN
                        desc_suggestion s
                ON
                        n.desc_norm = s.desc_norm
                WHERE
                        n.desc_t<>''
                AND     n.desc_t<>s.suggested_value )
        , search_violations AS
        (
                SELECT
                        'V_SEARCH'                                                                                                        AS RULENUMBER
                        ,'Variant SearchTerm Cluster'                                                                                     AS RULENAME
                        , 'Cluster='||n.search_norm||' -> suggested="'||s.suggested_value||'" (freq='||TO_VARCHAR(s.suggested_count)||')' AS DEFICIENCY_DESCRIPTION
                        , '100'                                                                                                           AS ERRORVALIDATION
                        ,'S_Teil'                                                                                                         AS AREA
                        ,'Teil'                                                                                                           AS RULEFIELD
                        , TO_VARCHAR(n.part_i_d)                                                                                          AS IDENTIFIER
                        ,n.search_t                                                                                                       AS DESCRIPTION
                        ,''                                                                                                               AS DESCRIPTION2
                        , 'Part'                                                                                                          AS CATEGORY
                        ,CURRENT_DATE                                                                                                     AS ANALYSISDATE
                        ,''                                                                                                               AS COMPANY
                        ,'Suchbegriff'                                                                                                    AS FIELDNAME
                FROM
                        norm n
                JOIN
                        search_suggestion s
                ON
                        n.search_norm = s.search_norm
                WHERE
                        n.search_t<>''
                AND     n.search_t<>s.suggested_value )
        , base_counts AS
        (
                SELECT
                        (
                                SELECT
                                        COUNT(*)
                                FROM
                                        norm
                                WHERE
                                        desc_t   <>''
                                AND     desc_norm<>'' ) AS desc_rows
                        , (
                                SELECT
                                        COUNT(*)
                                FROM
                                        norm
                                WHERE
                                        search_t   <>''
                                AND     search_norm<>'' ) AS search_rows
                FROM
                        DUMMY )
        , consistent_counts AS
        (
                SELECT
                        (
                                SELECT
                                        COUNT(*)
                                FROM
                                        norm n
                                JOIN
                                        desc_suggestion s
                                ON
                                        n.desc_norm=s.desc_norm
                                WHERE
                                        n.desc_t=s.suggested_value) AS desc_cons
                        , (
                                SELECT
                                        COUNT(*)
                                FROM
                                        norm n
                                JOIN
                                        search_suggestion s
                                ON
                                        n.search_norm=s.search_norm
                                WHERE
                                        n.search_t=s.suggested_value) AS search_cons
                FROM
                        DUMMY )
        , kpi AS
        (
                SELECT
                        CASE
                        WHEN
                                b.desc_rows=0
                        THEN
                                100
                        ELSE
                                ROUND(100*c.desc_cons/CAST(b.desc_rows AS DECIMAL(18,6)),2)
                        END AS desc_uniformity_pct
                        ,
                        CASE
                        WHEN
                                b.search_rows=0
                        THEN
                                100
                        ELSE
                                ROUND(100*c.search_cons/CAST(b.search_rows AS DECIMAL(18,6)),2)
                        END AS search_uniformity_pct
                FROM
                        base_counts b
                CROSS JOIN
                        consistent_counts c )
SELECT
        'CL0'                                                                                            AS RULENUMBER
        , 'Part Variant Uniformity Summary'                                                              AS RULENAME
        , 'DESC='||TO_VARCHAR(desc_uniformity_pct)||'%, SEARCH='||TO_VARCHAR(search_uniformity_pct)||'%' AS DEFICIENCY_DESCRIPTION
        , '0'                                                                                            AS ERRORVALIDATION
        ,'S_Teil'                                                                                        AS AREA
        ,'Teil'                                                                                          AS RULEFIELD
        , ''                                                                                             AS IDENTIFIER
        ,''                                                                                              AS DESCRIPTION
        ,''                                                                                              AS DESCRIPTION2
        , 'Part'                                                                                         AS CATEGORY
        ,CURRENT_DATE                                                                                    AS ANALYSISDATE
        ,''                                                                                              AS COMPANY
        ,'Teil'                                                                                          AS FIELDNAME
FROM
        kpi

UNION ALL

SELECT
        *
FROM
        desc_violations

UNION ALL

SELECT
        *
FROM
        search_violations
ORDER BY
        RULENUMBER
        , IDENTIFIER
