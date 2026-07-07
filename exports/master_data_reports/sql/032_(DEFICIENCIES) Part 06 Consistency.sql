WITH src AS (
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
  WHERE UPPER(MASTER_DATA_SUB_TYPE) = 'PART'
  AND part_archived = 'false'
),
base AS (
  SELECT
    s.*,
    COALESCE(TRIM(part_desc1), '') AS desc1_t,
    COALESCE(TRIM(part_desc2), '') AS desc2_t,
    COALESCE(TRIM(part_desc3), '') AS desc3_t,
    COALESCE(TRIM(part_desc4), '') AS desc4_t,
    COALESCE(TRIM(part_sort_desc), '') AS sort_desc_t,
    COALESCE(TRIM(part_search_term), '') AS search_t,
    COALESCE(TRIM(part_weight_unit), '') AS weight_unit_t,
    COALESCE(part_storage_weight,0) AS storage_weight_n,
    part_change_date AS chg_dt,
    COALESCE(TRIM(part_change_user),'') AS chg_user_t,
    part_creation_date AS crt_dt,
    COALESCE(TRIM(part_creation_user),'') AS crt_user_t
  FROM src s
),
checks_row AS (
  SELECT
    b.*,
    (
      CASE WHEN UPPER(MASTER_DATA_SUB_TYPE) <> 'PART' THEN '|SUBTYPE not PART' ELSE '' END
    ) || (
      CASE WHEN part_group IS NULL OR TRIM(part_group) = '' THEN '|PART_GROUP empty' ELSE '' END
    ) || (
      CASE WHEN part_tariff_number IS NOT NULL AND part_tariff_number NOT LIKE_REGEXPR '^[0-9]{4,12}$' THEN '|TARIFF bad pattern' ELSE '' END
    ) || (
      CASE WHEN part_storage_unit IS NULL OR TRIM(part_storage_unit) = '' THEN '|STORAGE_UNIT empty' ELSE '' END
    ) || (
      CASE WHEN part_b_o_m_unit IS NULL OR TRIM(part_b_o_m_unit) = '' THEN '|BOM_UNIT empty' ELSE '' END
    ) || (
      CASE WHEN storage_weight_n < 0 THEN '|STORAGE_WEIGHT negative' ELSE '' END
    ) || (
      CASE WHEN weight_unit_t <> '' AND weight_unit_t NOT LIKE_REGEXPR '^[0-9]{1,2}$' THEN '|WEIGHT_UNIT not correct' ELSE '' END
    ) || (
      CASE WHEN (desc1_t||desc2_t||desc3_t||desc4_t) = '' THEN '|ALL DESCRIPTIONS empty' ELSE '' END
    ) || (
      CASE WHEN sort_desc_t = '' AND search_t = '' THEN '|SORT_DESC and SEARCH_TERM empty' ELSE '' END
    ) || (
      CASE WHEN crt_dt IS NOT NULL AND chg_dt IS NOT NULL AND chg_dt < crt_dt THEN '|CHANGE_DATE before CREATE_DATE' ELSE '' END
    ) || (
      CASE WHEN crt_dt IS NOT NULL AND crt_user_t = '' THEN '|CREATION_USER empty' ELSE '' END
    ) || (
      CASE WHEN chg_dt IS NOT NULL AND chg_user_t = '' THEN '|CHANGE_USER empty' ELSE '' END
    ) AS deficiency_description
  FROM base b
),
id_dups AS (
  SELECT part_group, part_i_d, COUNT(*) AS cnt
  FROM base
  GROUP BY part_group, part_i_d
  HAVING COUNT(*) > 1
),
checks_dups AS (
  SELECT b.*, '|DUPLICATE PART_I_D within PART_GROUP (cnt=' || TO_VARCHAR(d.cnt) || ')' AS deficiency_description
  FROM base b
  JOIN id_dups d
    ON b.part_group = d.part_group AND b.part_i_d = d.part_i_d
),
unioned AS (
  SELECT * FROM checks_row
  UNION ALL
  SELECT * FROM checks_dups
)
SELECT
  '6' AS RULENUMBER,
  'Part Consistency' AS RULENAME,
  deficiency_description AS RULEDESCRIPTION,
  '100' AS ERRORVALIDATION,
  'S_Artikel' AS AREA,
  'Teil' AS RULEFIELD,
  part_i_d AS IDENTIFIER,
  desc1_t || ' ' || desc2_t || ' ' || desc3_t || ' ' || desc4_t AS DESCRIPTION,
  '' AS DESCRIPTION2,
  'Part' AS CATEGORY,
  CURRENT_DATE AS ANALYSISDATE,
  part_group AS COMPANY,
  'Teil' AS FIELDNAME,
  (CASE WHEN deficiency_description <> '' THEN 'check' ELSE 'ok' END) AS STATUS
FROM unioned
ORDER BY part_group, IDENTIFIER
