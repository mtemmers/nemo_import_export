-- Data Quality Rule Set: Uniqueness checks for Parts (SAP HANA)
WITH T1 AS (
  SELECT
      part_i_d,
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
      master_data_sub_type
  FROM $schema.$table
  WHERE UPPER(master_data_sub_type) = 'PART'
    AND COALESCE(UPPER(TO_VARCHAR(part_archived)),'') <> 'TRUE'
),
base AS (
  SELECT
    t.*,
    UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(
      COALESCE(part_desc1,'') || ' ' || COALESCE(part_desc2,'') || ' ' || COALESCE(part_desc3,'') || ' ' || COALESCE(part_desc4,'')
    )) WITH '')) AS desc_norm,
    UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(part_sort_desc,'')))   WITH '')) AS sort_desc_norm,
    UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(part_search_term,''))) WITH '')) AS search_term_norm,
    COALESCE(TO_VARCHAR(part_group),'')         AS part_group_t,
    COALESCE(TO_VARCHAR(part_tariff_number),'') AS part_tariff_number_t,
    COALESCE(TO_VARCHAR(part_storage_unit),'')  AS part_storage_unit_t
  FROM T1 t
),
keys_u AS (
  SELECT
    part_i_d,
    part_group_t,
    part_tariff_number_t,
    part_storage_unit_t,
    desc_norm,
    sort_desc_norm,
    search_term_norm,
    part_group_t || '|' || part_tariff_number_t || '|' || part_storage_unit_t || '|' || desc_norm || '|' || sort_desc_norm || '|' || search_term_norm AS key_norm
  FROM base
),
clusters AS (
  SELECT
    key_norm,
    COUNT(*)                 AS cnt_rows,
    COUNT(DISTINCT part_i_d) AS cnt_ids,
    CASE
                WHEN
                        COUNT(*) > 1
                THEN
                        'yes'
                ELSE
                        'no'
                END AS deficiency_description
  FROM keys_u
  WHERE key_norm <> ''
  GROUP BY key_norm
  HAVING COUNT(DISTINCT part_i_d) > 1
)
SELECT
        '2' AS RULENUMBER,
        'Part Uniqueness' AS RULENAME,
        CASE
        WHEN
                c.deficiency_description ='yes'
        THEN
               'Duplicate combination found: KEY_NORM=' || k.key_norm || ', DEFICIENCY=' || c.deficiency_description ELSE '' END AS RULEDESCRIPTION,
        TO_VARCHAR(c.cnt_rows) AS ERRORVALIDATION,
        'S_Artikel' AS AREA,
        'Teil' AS RULEFIELD,
        TO_VARCHAR(k.part_i_d) AS IDENTIFIER,
        k.key_norm AS DESCRIPTION,
        '' AS DESCRIPTION2,
        'Part' AS CATEGORY,
        CURRENT_DATE AS ANALYSISDATE,
        '' AS COMPANY,
        'Teil' AS FIELDNAME
		, CASE WHEN c.deficiency_description ='yes' THEN 'check' else 'ok' END AS STATUS
FROM keys_u k
LEFT JOIN clusters c
  ON k.key_norm = c.key_norm
