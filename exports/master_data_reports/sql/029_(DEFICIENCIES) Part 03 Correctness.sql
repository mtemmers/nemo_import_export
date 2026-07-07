WITH SRC AS (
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
	  part_change_date,
	  part_change_user,
	  part_creation_date,
	  part_creation_user,
      MASTER_DATA_SUB_TYPE
  FROM $schema.$table
  WHERE MASTER_DATA_SUB_TYPE LIKE_REGEXPR '^PART$' FLAG 'i'
  AND part_archived = 'false'
),
BASE AS (
  SELECT
      *,
      TRIM(COALESCE(TO_VARCHAR(part_i_d), '')) AS PARTID_T,
      TRIM(COALESCE(TO_VARCHAR(part_group), '')) AS GROUP_T,
      TRIM(COALESCE(TO_VARCHAR(part_tariff_number), '')) AS TARIFF_T,
      TRIM(COALESCE(TO_VARCHAR(part_storage_unit), '')) AS STORAGE_UNIT_T,
      TRIM(COALESCE(part_desc1,'')) AS DESC1_T,
      TRIM(COALESCE(part_desc2,'')) AS DESC2_T,
      TRIM(COALESCE(part_desc3,'')) AS DESC3_T,
      TRIM(COALESCE(part_desc4,'')) AS DESC4_T,
      TRIM(COALESCE(part_sort_desc,'')) AS SORTDESC_T,
      TRIM(COALESCE(part_search_term,'')) AS SEARCH_T,
      TRIM(COALESCE(TO_VARCHAR(part_b_o_m_unit),'')) AS BOMUNIT_T,
      TRIM(COALESCE(TO_VARCHAR(part_storage_weight),'')) AS STORWEIGHT_T,
      TRIM(COALESCE(TO_VARCHAR(part_weight_unit),'')) AS WEIGHTUNIT_T,
      UPPER(TRIM(COALESCE(MASTER_DATA_SUB_TYPE,''))) AS SUBTYPE_T
  FROM SRC
),
DQ AS (
  SELECT
      part_i_d,
      (
        CASE WHEN NOT (PARTID_T <> '' AND PARTID_T LIKE_REGEXPR '^[A-Za-z0-9_-]+$') THEN '|PART_I_D invalid' ELSE '' END ||
        CASE WHEN NOT (GROUP_T = '' OR GROUP_T LIKE_REGEXPR '^[A-Za-z0-9_-]+$') THEN '|PART_GROUP invalid' ELSE '' END ||
        CASE WHEN NOT (TARIFF_T = '' OR TARIFF_T LIKE_REGEXPR '^[0-9]{4,12}$') THEN '|TARIFF_NUMBER invalid' ELSE '' END ||
        CASE WHEN NOT (STORAGE_UNIT_T = '' OR STORAGE_UNIT_T LIKE_REGEXPR '^[A-Za-z0-9]{1,10}$') THEN '|STORAGE_UNIT invalid' ELSE '' END ||
        CASE WHEN NOT (DESC1_T <> '' AND DESC1_T NOT LIKE_REGEXPR '\\p{L}') THEN '|DESC1 invalid' ELSE '' END ||
        CASE WHEN NOT (DESC2_T <> '' AND DESC2_T NOT LIKE_REGEXPR '\\p{L}') THEN '|DESC2 invalid' ELSE '' END ||
        CASE WHEN NOT (DESC3_T <> '' AND DESC3_T NOT LIKE_REGEXPR '\\p{L}') THEN '|DESC3 invalid' ELSE '' END ||
        CASE WHEN NOT (DESC4_T <> '' AND DESC4_T NOT LIKE_REGEXPR '\\p{L}') THEN '|DESC4 invalid' ELSE '' END ||
        CASE WHEN NOT (SORTDESC_T <> '' AND SORTDESC_T NOT LIKE_REGEXPR '\\p{L}') THEN '|SORTDESC invalid' ELSE '' END ||
        CASE WHEN NOT (SEARCH_T <> '' AND SEARCH_T NOT LIKE_REGEXPR '^[0-9\\p{L}\\s-]+$' FLAG 'i') THEN '|SEARCHTERM invalid' ELSE '' END ||
        CASE WHEN NOT (BOMUNIT_T <> '' AND BOMUNIT_T LIKE_REGEXPR '^[A-Za-z0-9]{1,10}$') THEN '|BOM_UNIT invalid' ELSE '' END ||
        CASE WHEN NOT (STORWEIGHT_T <> '' AND STORWEIGHT_T LIKE_REGEXPR '^[0-9]+(\\.[0-9]+)?$') THEN '|STORAGE_WEIGHT invalid' ELSE '' END ||
        CASE WHEN NOT (WEIGHTUNIT_T <> '' AND WEIGHTUNIT_T NOT LIKE_REGEXPR '^\\p{N}{1,2}$') THEN '|WEIGHT_UNIT invalid' ELSE '' END ||
        CASE WHEN NOT (SUBTYPE_T = 'PART') THEN '|MASTER_DATA_SUB_TYPE invalid' ELSE '' END
      ) AS DEFICIENCY_DESCRIPTION,
      part_desc1, part_desc2, part_desc3, part_desc4
  FROM BASE
)
SELECT
    '4' AS RULENUMBER,
    'Part Correctness' AS RULENAME,
    DEFICIENCY_DESCRIPTION AS RULEDESCRIPTION,
    LENGTH(REPLACE_REGEXPR ('[^\|]' IN DEFICIENCY_DESCRIPTION WITH '')) AS ERRORVALIDATION,
    'S_Teil' AS AREA,
    'Teil' AS RULEFIELD,
    part_i_d AS IDENTIFIER,
    TRIM(part_desc1 || ' ' || part_desc2 || ' ' || part_desc3 || ' ' || part_desc4) AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Part' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    'Teil' AS FIELDNAME,
    CASE WHEN DEFICIENCY_DESCRIPTION <> '' THEN 'check' ELSE 'ok' END AS STATUS
FROM DQ
