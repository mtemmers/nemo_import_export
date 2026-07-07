-- Data Quality Rule Set: Nonredundant checks for Part (SAP HANA)
WITH T1 AS (
  SELECT
      part_i_d                       AS part_id,
      part_group                     AS part_group,
      part_tariff_number             AS tariff_no,
      part_storage_unit              AS lme,
      part_archived                  AS archived,
      part_desc1                     AS desc1,
      part_desc2                     AS desc2,
      part_desc3                     AS desc3,
      part_desc4                     AS desc4,
      part_sort_desc                 AS sort_desc,
      part_search_term               AS search_term,
      part_b_o_m_unit                AS bom_me,
      part_storage_weight            AS weight_per_lme,
      part_weight_unit               AS weight_unit,
      MASTER_DATA_SUB_TYPE
  FROM $schema.$table
  WHERE MASTER_DATA_SUB_TYPE LIKE_REGEXPR '^part$' FLAG 'i'
    AND COALESCE(UPPER(TO_VARCHAR(part_archived)),'N') IN ('N','FALSE','0')
),
BASE AS (
  SELECT
      *,
      TRIM(part_id) || ' – ' ||
      TRIM(
        TRIM(COALESCE(desc1,'')) ||
        CASE WHEN TRIM(COALESCE(desc2,'')) <> '' THEN ' ' || TRIM(desc2) ELSE '' END ||
        CASE WHEN TRIM(COALESCE(desc3,'')) <> '' THEN ' ' || TRIM(desc3) ELSE '' END ||
        CASE WHEN TRIM(COALESCE(desc4,'')) <> '' THEN ' ' || TRIM(desc4) ELSE '' END
      ) AS display_name,

      UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(part_id)) WITH '')) AS part_n,
      UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(desc1,'') || ' ' || COALESCE(desc2,'') || ' ' || COALESCE(desc3,'') || ' ' || COALESCE(desc4,''))) WITH '')) AS desc_n,
      COALESCE(UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(sort_desc)) WITH '')), '')    AS sort_n,
      COALESCE(UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(search_term)) WITH '')), '')  AS search_n,
      COALESCE(UPPER(TRIM(part_group)) , '~NULL~') AS group_n,
      COALESCE(UPPER(TRIM(tariff_no))  , '~NULL~') AS tariff_n,
      COALESCE(UPPER(TRIM(lme))        , '~NULL~') AS lme_n,
      COALESCE(UPPER(TRIM(bom_me))     , '')       AS bomme_n,

      SUBSTRING(UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(desc1,'') || ' ' || COALESCE(desc2,'') || ' ' || COALESCE(desc3,'') || ' ' || COALESCE(desc4,''))) WITH '')),1,2)  AS desc_p2,
      SUBSTRING(UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(COALESCE(desc1,'') || ' ' || COALESCE(desc2,'') || ' ' || COALESCE(desc3,'') || ' ' || COALESCE(desc4,''))) WITH '')),1,8)  AS desc_p8,
      SUBSTRING(UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(part_id)) WITH '')),1,8) AS part_p8,
      SUBSTRING(COALESCE(UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(sort_desc)) WITH '')),''),1,3) AS sort_p3,
      SUBSTRING(COALESCE(UPPER(REPLACE_REGEXPR('[^A-Z0-9]' IN UPPER(TRIM(search_term)) WITH '')),''),1,3) AS search_p3
  FROM T1
),
CANDS AS (
  SELECT group_n, tariff_n, lme_n, desc_p2
  FROM BASE
  GROUP BY group_n, tariff_n, lme_n, desc_p2
  HAVING COUNT(*) > 1
),
BASE2 AS (
  SELECT b.*
  FROM BASE b
  JOIN CANDS c
    ON b.group_n = c.group_n
   AND b.tariff_n = c.tariff_n
   AND b.lme_n = c.lme_n
   AND b.desc_p2 = c.desc_p2
),
PAIRS AS (
  SELECT
      a.part_id      AS part_a,  a.display_name AS disp_a,
      b.part_id      AS part_b,  b.display_name AS disp_b,

      a.part_n AS part_a_n,  b.part_n AS part_b_n,
      a.desc_n AS desc_a_n,  b.desc_n AS desc_b_n,
      a.sort_n AS sort_a_n,  b.sort_n AS sort_b_n,
      a.search_n AS such_a_n,b.search_n AS such_b_n,
      a.bomme_n AS bomme_a_n,b.bomme_n AS bomme_b_n,
      a.weight_per_lme AS wght_a, b.weight_per_lme AS wght_b,
      a.weight_unit    AS wghtu_a,b.weight_unit    AS wghtu_b,

      /* eindeutig aliasierte Prefix-Spalten */
      a.desc_p8  AS a_desc_p8,
      b.desc_p8  AS b_desc_p8,
      a.part_p8  AS a_part_p8,
      b.part_p8  AS b_part_p8,
      a.sort_p3  AS a_sort_p3,
      b.sort_p3  AS b_sort_p3,
      a.search_p3 AS a_search_p3,
      b.search_p3 AS b_search_p3
  FROM BASE2 a
  JOIN BASE2 b
    ON COALESCE(a.part_id,'') < COALESCE(b.part_id,'')
   AND a.group_n  = b.group_n
   AND a.tariff_n = b.tariff_n
   AND a.lme_n    = b.lme_n
   AND a.desc_p2  = b.desc_p2
   AND (a.desc_p8 = b.desc_p8 OR a.part_p8 = b.part_p8)
),
SCORED AS (
  SELECT
      part_a, disp_a, part_b, disp_b,

      /* TEIL (exact / near via Prefix) */
      CASE
        WHEN part_a_n = part_b_n THEN 1.0
        WHEN a_part_p8 IS NOT NULL AND a_part_p8 = b_part_p8 THEN 0.7
        ELSE 0.0
      END AS s_part,

      /* Bezeichnung (exact / near via längeres Prefix) */
      CASE
        WHEN desc_a_n = desc_b_n THEN 1.0
        WHEN a_desc_p8 IS NOT NULL AND a_desc_p8 = b_desc_p8 THEN 0.75
        ELSE 0.0
      END AS s_desc,

      /* Sortierbezeichnung (Prefix) */
      CASE
        WHEN sort_a_n <> '' AND sort_a_n = sort_b_n THEN 1.0
        WHEN a_sort_p3 <> '' AND a_sort_p3 = b_sort_p3 THEN 0.8
        ELSE 0.0
      END AS s_sort,

      /* Suchbegriff (Prefix) */
      CASE
        WHEN such_a_n <> '' AND such_a_n = such_b_n THEN 1.0
        WHEN a_search_p3 <> '' AND a_search_p3 = b_search_p3 THEN 0.7
        ELSE 0.0
      END AS s_such,

      /* Stücklistenmengeneinheit (exact) */
      CASE WHEN bomme_a_n <> '' AND bomme_a_n = bomme_b_n THEN 1.0 ELSE 0.0 END AS s_bomme,

      /* Gewicht + Einheit (kontinuierlich) */
      CASE
        WHEN wghtu_a IS NULL OR wghtu_b IS NULL OR wght_a IS NULL OR wght_b IS NULL THEN 0.0
        WHEN UPPER(TRIM(wghtu_a)) <> UPPER(TRIM(wghtu_b)) THEN 0.0
        WHEN GREATEST(ABS(wght_a), ABS(wght_b)) = 0 THEN 0.0
        ELSE ROUND(1 - ABS(wght_a - wght_b) / GREATEST(ABS(wght_a), ABS(wght_b)), 4)
      END AS s_weight
  FROM PAIRS
),
FINAL AS (
  SELECT
      part_a, disp_a, part_b, disp_b,
      ROUND(0.40*s_part + 0.35*s_desc + 0.10*s_sort + 0.05*s_such + 0.05*s_bomme + 0.05*s_weight, 4) AS match_score
  FROM SCORED
)
SELECT
    part_a, disp_a,
    part_b, disp_b,
    match_score,
    CASE
      WHEN match_score >= 0.85 THEN 'check'
      ELSE 'ok'
    END AS status
FROM FINAL
