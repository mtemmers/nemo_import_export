WITH part_src AS (
    SELECT DISTINCT
        TRIM(CAST(COMPANY AS NVARCHAR(256)))   AS COMPANY,
        TRIM(CAST(PART_I_D AS NVARCHAR(256)))  AS PART_I_D,
        part_group,
        part_tariff_number,
        part_storage_unit,
        part_archived,
        part_desc1,
        part_desc2,
        part_desc3,
        part_desc4,
        part_sort_desc,
        part_search_term,
        part_b_o_m_unit,
        part_storage_weight,
        part_weight_unit,
        part_change_date,
        part_change_user,
        part_creation_date,
        part_creation_user,
        TRIM(
            COALESCE(part_desc1,'') || ' ' ||
            COALESCE(part_desc2,'') || ' ' ||
            COALESCE(part_desc3,'') || ' ' ||
            COALESCE(part_desc4,'')
        ) AS part_desc_all
    FROM
        $schema.$table
    WHERE
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'PART'
		AND UPPER(part_archived) <> 'TRUE'
),
proc_src AS (
    SELECT DISTINCT
        TRIM(CAST(COMPANY AS NVARCHAR(256)))  AS COMPANY,
        TRIM(CAST(PART_I_D AS NVARCHAR(256))) AS PART_I_D
    FROM
        $schema."pa_export"
    WHERE
        PART_I_D IS NOT NULL
),
joined AS (
    SELECT
        p.*,
        CASE 
            WHEN x.PART_I_D IS NOT NULL 
            THEN 'ok' 
            ELSE 'check' 
        END AS presence
    FROM
        part_src p
        LEFT JOIN proc_src x
          ON p.COMPANY = x.COMPANY
         AND p.PART_I_D = x.PART_I_D
)
SELECT
    '10'                           AS RULENUMBER,
    'Part Relevancy'               AS RULENAME,
    CASE 
        WHEN presence = 'check' 
        THEN 'Part not in Business Processes' 
        ELSE '' 
    END                            AS DEFICIENCY_DESCRIPTION,
    '100'                          AS ERRORVALIDATION,
    'S_Artikel'                       AS AREA,
    'Teil'                         AS RULEFIELD,
    PART_I_D                       AS IDENTIFIER,
    part_desc_all                  AS DESCRIPTION,
    part_sort_desc                 AS DESCRIPTION2,
    'Part'                         AS CATEGORY,
    CURRENT_DATE                   AS ANALYSISDATE,
    TO_VARCHAR(COMPANY)            AS COMPANY,
    'Teil'                         AS FIELDNAME,
    presence                       AS STATUS
FROM joined
