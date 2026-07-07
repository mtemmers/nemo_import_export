-- Data Quality Rule Set: Accuracy checks for Parts (SAP HANA)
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
      /* optional */
      MASTER_DATA_SUB_TYPE,
      COMPANY
  FROM $schema.$table
  /* Optionales Filtern */
  WHERE MASTER_DATA_SUB_TYPE = 'Part'
  AND part_archived = 'false'
),
base AS (
  SELECT
      /* keep originals */
      s.*,
      /* normalized helpers */
      COALESCE(TRIM(part_i_d), '')               AS part_id_t,
      COALESCE(TRIM(part_group), '')             AS part_group_t,
      COALESCE(TRIM(part_tariff_number), '')     AS tariff_t,
      COALESCE(TRIM(part_storage_unit), '')      AS lme_t,
      COALESCE(TRIM(part_archived), '')          AS archived_t,
      COALESCE(TRIM(part_desc1), '')             AS d1_t,
      COALESCE(TRIM(part_desc2), '')             AS d2_t,
      COALESCE(TRIM(part_desc3), '')             AS d3_t,
      COALESCE(TRIM(part_desc4), '')             AS d4_t,
      COALESCE(TRIM(part_sort_desc), '')         AS sort_t,
      COALESCE(TRIM(part_search_term), '')       AS search_t,
      COALESCE(TRIM(part_b_o_m_unit), '')        AS bomme_t,
      part_storage_weight                        AS weight_v,
      COALESCE(TRIM(part_weight_unit), '')       AS weight_u_t,
      part_change_date                           AS chg_dt,
      COALESCE(TRIM(part_change_user), '')       AS chg_user_t,
      part_creation_date                         AS crt_dt,
      COALESCE(TRIM(part_creation_user), '')     AS crt_user_t,
      /* display name */
      REPLACE_REGEXPR('\s+' IN (
        COALESCE(TRIM(part_desc1),'') || ' ' || COALESCE(TRIM(part_desc2),'') || ' ' ||
        COALESCE(TRIM(part_desc3),'') || ' ' || COALESCE(TRIM(part_desc4),'')
      ) WITH ' ') AS part_desc_full
  FROM src s
),
checks AS (
  SELECT
    b.*,
    /* Build deficiency list efficiently, using minimal regex */
    (
      /* part_i_d */
      CASE WHEN part_id_t <> '' AND part_i_d <> part_id_t THEN '|PART_ID with whitespaces'
           WHEN part_id_t <> '' AND part_id_t NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i' THEN '|PART_ID no letters/digits'
           ELSE '' END
    ) || (
      /* part_group */
      CASE WHEN part_group_t <> '' AND part_group <> part_group_t THEN '|PART_GROUP with whitespaces'
           WHEN part_group_t <> '' AND part_group_t NOT LIKE_REGEXPR '^[A-Z0-9_\-]+$' FLAG 'i' THEN '|PART_GROUP bad chars'
           ELSE '' END
    ) || (
      /* part_tariff_number (Zolltarifnummer): allow 6-12 digits */
      CASE WHEN tariff_t <> '' AND part_tariff_number <> tariff_t THEN '|TARIC with whitespaces'
           WHEN tariff_t <> '' AND tariff_t NOT LIKE_REGEXPR '^\p{N}{6,12}$' THEN '|TARIC wrong pattern'
           ELSE '' END
    ) || (
      /* part_storage_unit (LME) */
      CASE WHEN lme_t <> '' AND part_storage_unit <> lme_t THEN '|LME with whitespaces'
           WHEN lme_t NOT LIKE_REGEXPR '^[0-9]{1,2}$' THEN '|LME wrong pattern'
           ELSE '' END
    ) || (
      /* part_archived allowed set */
      CASE WHEN archived_t <> '' AND UPPER(archived_t) NOT IN ('Y','N','TRUE','FALSE','0','1') THEN '|ARCHIVED invalid'
           ELSE '' END
    ) || (
      /* descriptions */
      CASE WHEN d1_t <> '' AND part_desc1 <> d1_t THEN '|DESC1 with whitespaces'
           ELSE '' END
    ) || (
      CASE WHEN d2_t <> '' AND part_desc2 <> d2_t THEN '|DESC2 with whitespaces' ELSE '' END
    ) || (
      CASE WHEN d3_t <> '' AND part_desc3 <> d3_t THEN '|DESC3 with whitespaces' ELSE '' END
    ) || (
      CASE WHEN d4_t <> '' AND part_desc4 <> d4_t THEN '|DESC4 with whitespaces' ELSE '' END
    ) || (
      /* sort desc optional */
      CASE WHEN sort_t <> '' AND part_sort_desc <> sort_t THEN '|SORT_DESC with whitespaces' ELSE '' END
    ) || (
      /* search term optional, restrict to letters/digits/space/hyphen */
      CASE WHEN search_t <> '' AND search_t NOT LIKE_REGEXPR '^[0-9\p{L}\s\-\.&]+$' FLAG 'i' THEN '|SEARCH_TERM bad pattern' ELSE '' END
    ) || (
      /* BOM ME */
      CASE WHEN bomme_t <> '' AND (part_b_o_m_unit <> bomme_t OR bomme_t NOT LIKE_REGEXPR '^[0-9]{1,2}$') THEN '|BOM_ME wrong pattern' ELSE '' END
    ) || (
      /* Weight and unit */
      CASE WHEN weight_v IS NULL THEN ''
           WHEN weight_v < 0 THEN '|WEIGHT negative'
           WHEN weight_u_t <> '' AND part_weight_unit <> weight_u_t THEN '|WEIGHT_UNIT with whitespaces'
           WHEN weight_u_t <> '' AND weight_u_t NOT LIKE_REGEXPR '^[0-9]{1,2}$' THEN '|WEIGHT_UNIT wrong pattern'
           ELSE '' END
    ) || (
      /* Dates & users */
      CASE WHEN crt_dt IS NULL THEN '|CREATION_DATE empty' ELSE '' END
    ) || (
      CASE WHEN crt_dt IS NOT NULL AND crt_user_t = '' THEN '|CREATION_USER empty' ELSE '' END
    ) || (
      CASE WHEN chg_dt IS NOT NULL AND chg_user_t = '' THEN '|CHANGE_USER empty' ELSE '' END
    ) || (
      CASE WHEN chg_dt IS NOT NULL AND crt_dt IS NOT NULL AND chg_dt < crt_dt THEN '|CHANGE_DATE before CREATE_DATE' ELSE '' END
    ) || (
      CASE WHEN (chg_dt IS NOT NULL AND chg_dt > CURRENT_DATE) OR (crt_dt IS NOT NULL AND crt_dt > CURRENT_DATE) THEN '|DATE in future' ELSE '' END
    ) AS deficiency_description
  FROM base b
)
SELECT
    '5' AS RULENUMBER,
    'Part Accuracy (' || LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH '')) || ' issues)' AS RULENAME,
    deficiency_description AS RULEDESCRIPTION,
    LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH '')) AS ERRORVALIDATION,

    /* Dimensions */
    'S_Artikel' AS AREA,
    'Teil'      AS RULEFIELD,
    part_i_d    AS IDENTIFIER,
    part_desc_full AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Part' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Teil' AS FIELDNAME,
	CASE WHEN DEFICIENCY_DESCRIPTION <> '' THEN 'check' ELSE 'ok' END AS STATUS
FROM checks
ORDER BY ERRORVALIDATION DESC, part_i_d
