WITH T1 AS (
    SELECT
        company,
        part_a_b_c_classification,
        part_archived,
        part_b_m_e_factor,
        part_b_o_m_factor,
        part_b_o_m_formula,
        part_bom_line_type,
        part_b_o_m_unit,
        part_business_unit,
        part_business_unit_desc,
        part_change_date,
        part_change_user,
        part_creation_date,
        part_creation_user,
        part_c_r_o_warehouse,
        part_desc1,
        part_desc2,
        part_desc3,
        part_desc4,
        part_group,
        part_group_desc,
        part_i_d,
        part_min_replenishment_time,
        part_o_i_d,
        part_origin_country,
        part_replenishment_time,
        part_search_term,
        part_selection,
        part_s_m_e_factor,
        part_sort_desc,
        part_state,
        part_storage_unit,
        part_storage_weight,
        part_supplier_replenishment,
        part_tariff_number,
        part_time_unit_replenishment,
        part_type,
        part_type_description,
        part_unit_replenishment,
        part_variant_type,
        part_variant_type_desc,
        part_weight,
        part_weight_confirmed,
        part_weight_unit,
        part_work_group
    FROM
        $schema.$table
    WHERE
        MASTER_DATA_SUB_TYPE LIKE_REGEXPR '^part$' FLAG 'i'
      AND PART_ARCHIVED = 'false'
),
T2 AS (
    SELECT
        *,
        (
            CASE
              WHEN TRIM(part_a_b_c_classification) = '' OR part_a_b_c_classification IS NULL
              THEN '|part_a_b_c_classification empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_weight) = '' OR part_weight IS NULL
              THEN '|part_weight empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_type) = '' OR part_type IS NULL
              THEN '|part_type empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_tariff_number) = '' OR part_tariff_number IS NULL
              THEN '|part_tariff_number empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_bom_line_type) = '' OR part_bom_line_type IS NULL
              THEN '|part_bom_line_type empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_business_unit) = '' OR part_business_unit IS NULL
              THEN '|part_business_unit empty' ELSE '' END
        )
        ||
        (
            -- ##########################################################################
            -- part_desc1–4 als Gesamtheit prüfen
            -- ##########################################################################
            CASE
              WHEN TRIM(
                     COALESCE(part_desc1,'') ||
                     COALESCE(part_desc2,'') ||
                     COALESCE(part_desc3,'') ||
                     COALESCE(part_desc4,'')
                   ) = ''
              THEN '|part_desc(1-4) empty'
              ELSE ''
            END
        )
        ||
        (
            CASE
              WHEN TRIM(part_group) = '' OR part_group IS NULL
              THEN '|part_group empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_origin_country) = '' OR part_origin_country IS NULL
              THEN '|part_origin_country empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_search_term) = '' OR part_search_term IS NULL
              THEN '|part_search_term empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_selection) = '' OR part_selection IS NULL
              THEN '|part_selection empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_sort_desc) = '' OR part_sort_desc IS NULL
              THEN '|part_sort_desc empty' ELSE '' END
        )
        ||
        (
            CASE
              WHEN TRIM(part_storage_weight) = '' OR part_storage_weight IS NULL
              THEN '|part_storage_weight empty' ELSE '' END
        ) AS DEFICIENCY_DESCRIPTION
    FROM T1
)
SELECT
    '1' AS RULENUMBER,
    'Part Completeness - Last change: ' || TO_VARCHAR(part_change_date) ||
        ' - Createdate: ' || TO_VARCHAR(part_creation_date) AS RULENAME,
    DEFICIENCY_DESCRIPTION AS RULEDESCRIPTION,
    LENGTH(REPLACE_REGEXPR('[^\\|]' IN DEFICIENCY_DESCRIPTION WITH '')) AS ERRORVALIDATION,
    'S_Artikel' AS AREA,
    'Teil'      AS RULEFIELD,
    part_i_d    AS IDENTIFIER,
    TRIM(part_desc1 || ' ' || part_desc2 || ' ' || part_desc3 || ' ' || part_desc4) AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Part' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Teil' AS FIELDNAME,
    CASE WHEN DEFICIENCY_DESCRIPTION != '' THEN 'check' ELSE 'ok' END AS STATUS
FROM T2
