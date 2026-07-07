WITH base AS (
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
      /* optional, falls vorhanden */
      MASTER_DATA_SUB_TYPE,
      COMPANY,

      /* Letztes Änderungsereignis (Fallback auf Creation) */
      COALESCE(part_change_date, part_creation_date) AS last_change_dt,

      /* Tage seit letzter Änderung in SAP HANA: DAYS_BETWEEN */
      DAYS_BETWEEN(COALESCE(part_change_date, part_creation_date), CURRENT_DATE) AS days_since_change,

      /* kompakte Anzeigename */
      TRIM(
        COALESCE(part_desc1,'') ||
        CASE WHEN TRIM(COALESCE(part_desc2,'')) <> '' THEN ' ' || TRIM(part_desc2) ELSE '' END ||
        CASE WHEN TRIM(COALESCE(part_desc3,'')) <> '' THEN ' ' || TRIM(part_desc3) ELSE '' END ||
        CASE WHEN TRIM(COALESCE(part_desc4,'')) <> '' THEN ' ' || TRIM(part_desc4) ELSE '' END
      ) AS part_desc_full
  FROM $schema.$table
  /* Optionales Filtern */
  WHERE MASTER_DATA_SUB_TYPE = 'Part'
  AND part_archived = 'false'
)
SELECT
    '5' AS RULENUMBER,
    'Part Timeliness - Last change: ' || TO_VARCHAR(part_change_date) || ' - Createdate: ' || TO_VARCHAR(part_creation_date) AS RULENAME,
    CASE
      WHEN last_change_dt IS NULL            THEN 'unknown'
      WHEN days_since_change <= 365          THEN 'fresh (≤1y)'
      WHEN days_since_change <= 1095         THEN 'aging (≤3y)'
      WHEN days_since_change <= 1825         THEN 'stale (≤5y)'
      ELSE                                       'very stale (>5y)'
    END AS RULEDESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Artikel' AS AREA,
    'Teil'   AS RULEFIELD,
    part_i_d AS IDENTIFIER,
    part_desc_full AS DESCRIPTION,
    'Days since change ' || days_since_change AS DESCRIPTION2,
    'Part' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Teil' AS FIELDNAME,
    CASE WHEN days_since_change > 1095 THEN 'check' ELSE 'ok' END AS STATUS
FROM base
