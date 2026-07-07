-- Data Quality Rule Set: Variant Clustering & Suggestion for Address Fields (SAP HANA)
-- Ziel: Unterschiedliche Schreibweisen clustern und je Cluster den häufigsten Wert als Vorschlag liefern.

WITH src AS (
  SELECT
      ADDRESS_I_D,
      CUSTOMER_I_D,
      MASTER_DATA_SUB_TYPE,
      COMPANY,
      ADDRESS_NAME,
      ADDRESS_NAME2,
      ADDRESS_NAME3,
      ADDRESS_STREET,
      ADDRESS_STREET_NO,
      ADDRESS_Z_I_P_CODE,
      ADDRESS_CITY,
      ADDRESS_COUNTRY,
      ADDRESS_TELEPHONE,
      ADDRESS_E_MAIL,
      ADDRESS_SEARCH_TERM,
      ADDRESS_U_R_L,
      CUSTOMER_INDUSTRY,
      CUSTOMER_CREDIT_TERMS_DESC,
      CUSTOMER_PAYMENT_METHOD,
      CUSTOMER_PRICE_GROUP,
      CUSTOMER_CHANGE_DATE,
      CUSTOMER_CHANGE_USER,
      CUSTOMER_CREATION_DATE,
      CUSTOMER_CREATION_USER
  FROM $schema.$table
  WHERE UPPER(MASTER_DATA_SUB_TYPE) = 'CUSTOMER'
),

-- Normalisierung: Großschreibung, Umlaute -> AE/OE/UE/SS, Sonderzeichen entfernen
base AS (
  SELECT
    s.*,

    -- Trimmed Originals
    TRIM(COALESCE(ADDRESS_STREET, ''))      AS street_t,
    TRIM(COALESCE(ADDRESS_CITY,   ''))      AS city_t,
    TRIM(COALESCE(ADDRESS_NAME,   ''))      AS name1_t,
    TRIM(COALESCE(ADDRESS_NAME2,  ''))      AS name2_t,
    TRIM(COALESCE(ADDRESS_NAME3,  ''))      AS name3_t,

    -- Kontextschlüssel (Cluster-Scope): Company + Country + ZIP
    UPPER(TRIM(COALESCE(COMPANY, '')))               AS company_t,
    UPPER(TRIM(COALESCE(ADDRESS_COUNTRY, '')))       AS country_t,
    REPLACE_REGEXPR('[^0-9]' IN TRIM(TO_VARCHAR(ADDRESS_Z_I_P_CODE)) WITH '') AS zip_t,

    -- Umlautersatz auf Uppercase anwenden
    -- STREET
    REPLACE(
      REPLACE(
        REPLACE(
          REPLACE(
            UPPER(TRIM(COALESCE(ADDRESS_STREET,''))),
          'Ä','AE'),'Ö','OE'),'Ü','UE'),
    'ß','SS') AS street_upper,
    -- CITY
    REPLACE(
      REPLACE(
        REPLACE(
          REPLACE(
            UPPER(TRIM(COALESCE(ADDRESS_CITY,''))),
          'Ä','AE'),'Ö','OE'),'Ü','UE'),
    'ß','SS') AS city_upper,
    -- NAME1..3
    REPLACE(REPLACE(REPLACE(REPLACE(UPPER(TRIM(COALESCE(ADDRESS_NAME,'' ))),'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS')  AS name1_upper,
    REPLACE(REPLACE(REPLACE(REPLACE(UPPER(TRIM(COALESCE(ADDRESS_NAME2,''))),'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS')  AS name2_upper,
    REPLACE(REPLACE(REPLACE(REPLACE(UPPER(TRIM(COALESCE(ADDRESS_NAME3,''))),'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS')  AS name3_upper
  FROM src s
),

-- Voll-Normalisierung für Clustering: nur A-Z0-9 behalten
norm AS (
  SELECT
    b.*,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.street_upper WITH '') AS street_norm,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.city_upper   WITH '') AS city_norm,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.name1_upper  WITH '') AS name1_norm,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.name2_upper  WITH '') AS name2_norm,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.name3_upper  WITH '') AS name3_norm
  FROM base b
),

-- Helper: generische Zählung und Rang je Cluster (= Kontext + Normalform des Feldes)
-- STREET
street_counts AS (
  SELECT
    company_t, country_t, zip_t, street_norm,
    street_t AS original_value,
    COUNT(*) AS cnt,
    ROW_NUMBER() OVER (
      PARTITION BY company_t, country_t, zip_t, street_norm
      ORDER BY COUNT(*) DESC, MIN(street_t) ASC
    ) AS rnk
  FROM norm
  WHERE street_t <> '' AND street_norm <> ''
  GROUP BY company_t, country_t, zip_t, street_norm, street_t
),
street_suggestion AS (
  SELECT company_t, country_t, zip_t, street_norm,
         original_value AS suggested_value, cnt AS suggested_count
  FROM street_counts
  WHERE rnk = 1
),

-- CITY
city_counts AS (
  SELECT
    company_t, country_t, zip_t, city_norm,
    city_t AS original_value,
    COUNT(*) AS cnt,
    ROW_NUMBER() OVER (
      PARTITION BY company_t, country_t, zip_t, city_norm
      ORDER BY COUNT(*) DESC, MIN(city_t) ASC
    ) AS rnk
  FROM norm
  WHERE city_t <> '' AND city_norm <> ''
  GROUP BY company_t, country_t, zip_t, city_norm, city_t
),
city_suggestion AS (
  SELECT company_t, country_t, zip_t, city_norm,
         original_value AS suggested_value, cnt AS suggested_count
  FROM city_counts
  WHERE rnk = 1
),

-- NAME1
name1_counts AS (
  SELECT
    company_t, country_t, zip_t, name1_norm,
    name1_t AS original_value,
    COUNT(*) AS cnt,
    ROW_NUMBER() OVER (
      PARTITION BY company_t, country_t, zip_t, name1_norm
      ORDER BY COUNT(*) DESC, MIN(name1_t) ASC
    ) AS rnk
  FROM norm
  WHERE name1_t <> '' AND name1_norm <> ''
  GROUP BY company_t, country_t, zip_t, name1_norm, name1_t
),
name1_suggestion AS (
  SELECT company_t, country_t, zip_t, name1_norm,
         original_value AS suggested_value, cnt AS suggested_count
  FROM name1_counts
  WHERE rnk = 1
),

-- NAME2
name2_counts AS (
  SELECT
    company_t, country_t, zip_t, name2_norm,
    name2_t AS original_value,
    COUNT(*) AS cnt,
    ROW_NUMBER() OVER (
      PARTITION BY company_t, country_t, zip_t, name2_norm
      ORDER BY COUNT(*) DESC, MIN(name2_t) ASC
    ) AS rnk
  FROM norm
  WHERE name2_t <> '' AND name2_norm <> ''
  GROUP BY company_t, country_t, zip_t, name2_norm, name2_t
),
name2_suggestion AS (
  SELECT company_t, country_t, zip_t, name2_norm,
         original_value AS suggested_value, cnt AS suggested_count
  FROM name2_counts
  WHERE rnk = 1
),

-- NAME3
name3_counts AS (
  SELECT
    company_t, country_t, zip_t, name3_norm,
    name3_t AS original_value,
    COUNT(*) AS cnt,
    ROW_NUMBER() OVER (
      PARTITION BY company_t, country_t, zip_t, name3_norm
      ORDER BY COUNT(*) DESC, MIN(name3_t) ASC
    ) AS rnk
  FROM norm
  WHERE name3_t <> '' AND name3_norm <> ''
  GROUP BY company_t, country_t, zip_t, name3_norm, name3_t
),
name3_suggestion AS (
  SELECT company_t, country_t, zip_t, name3_norm,
         original_value AS suggested_value, cnt AS suggested_count
  FROM name3_counts
  WHERE rnk = 1
),

-- Detail: alle Datensätze, deren Originalwert vom Vorschlag abweicht (innerhalb des gleichen Clusters)
street_violations AS (
  SELECT
    'V_STREET' AS RULENUMBER,
    'Variant Street Cluster' AS RULENAME,
    'Cluster=' || n.company_t || '|' || n.country_t || '|' || n.zip_t || '|' || n.street_norm ||
    ' -> suggested="' || s.suggested_value || '" (freq=' || TO_VARCHAR(s.suggested_count) || ')' AS DEFICIENCY_DESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Kunde' AS AREA,
    'Kunde' AS RULEFIELD,
    TO_VARCHAR(n.CUSTOMER_I_D) AS IDENTIFIER,
    n.street_t AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Customer' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    TO_VARCHAR(n.COMPANY) AS COMPANY,
    'Kunde' AS FIELDNAME
  FROM norm n
  JOIN street_suggestion s
    ON n.company_t = s.company_t
   AND n.country_t = s.country_t
   AND n.zip_t     = s.zip_t
   AND n.street_norm = s.street_norm
  WHERE n.street_t <> '' AND n.street_t <> s.suggested_value
),
city_violations AS (
  SELECT
    'V_CITY' AS RULENUMBER,
    'Variant City Cluster' AS RULENAME,
    'Cluster=' || n.company_t || '|' || n.country_t || '|' || n.zip_t || '|' || n.city_norm ||
    ' -> suggested="' || s.suggested_value || '" (freq=' || TO_VARCHAR(s.suggested_count) || ')' AS DEFICIENCY_DESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Kunde' AS AREA,
    'Kunde' AS RULEFIELD,
    TO_VARCHAR(n.CUSTOMER_I_D) AS IDENTIFIER,
    n.city_t AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Customer' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    TO_VARCHAR(n.COMPANY) AS COMPANY,
    'Kunde' AS FIELDNAME
  FROM norm n
  JOIN city_suggestion s
    ON n.company_t = s.company_t
   AND n.country_t = s.country_t
   AND n.zip_t     = s.zip_t
   AND n.city_norm = s.city_norm
  WHERE n.city_t <> '' AND n.city_t <> s.suggested_value
),
name1_violations AS (
  SELECT
    'V_NAME1' AS RULENUMBER,
    'Variant Name1 Cluster' AS RULENAME,
    'Cluster=' || n.company_t || '|' || n.country_t || '|' || n.zip_t || '|' || n.name1_norm ||
    ' -> suggested="' || s.suggested_value || '" (freq=' || TO_VARCHAR(s.suggested_count) || ')' AS DEFICIENCY_DESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Kunde' AS AREA,
    'Kunde' AS RULEFIELD,
    TO_VARCHAR(n.CUSTOMER_I_D) AS IDENTIFIER,
    n.name1_t AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Customer' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    TO_VARCHAR(n.COMPANY) AS COMPANY,
    'Kunde' AS FIELDNAME
  FROM norm n
  JOIN name1_suggestion s
    ON n.company_t = s.company_t
   AND n.country_t = s.country_t
   AND n.zip_t     = s.zip_t
   AND n.name1_norm = s.name1_norm
  WHERE n.name1_t <> '' AND n.name1_t <> s.suggested_value
),
name2_violations AS (
  SELECT
    'V_NAME2' AS RULENUMBER,
    'Variant Name2 Cluster' AS RULENAME,
    'Cluster=' || n.company_t || '|' || n.country_t || '|' || n.zip_t || '|' || n.name2_norm ||
    ' -> suggested="' || s.suggested_value || '" (freq=' || TO_VARCHAR(s.suggested_count) || ')' AS DEFICIENCY_DESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Kunde' AS AREA,
    'Kunde' AS RULEFIELD,
    TO_VARCHAR(n.CUSTOMER_I_D) AS IDENTIFIER,
    n.name2_t AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Customer' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    TO_VARCHAR(n.COMPANY) AS COMPANY,
    'Kunde' AS FIELDNAME
  FROM norm n
  JOIN name2_suggestion s
    ON n.company_t = s.company_t
   AND n.country_t = s.country_t
   AND n.zip_t     = s.zip_t
   AND n.name2_norm = s.name2_norm
  WHERE n.name2_t <> '' AND n.name2_t <> s.suggested_value
),
name3_violations AS (
  SELECT
    'V_NAME3' AS RULENUMBER,
    'Variant Name3 Cluster' AS RULENAME,
    'Cluster=' || n.company_t || '|' || n.country_t || '|' || n.zip_t || '|' || n.name3_norm ||
    ' -> suggested="' || s.suggested_value || '" (freq=' || TO_VARCHAR(s.suggested_count) || ')' AS DEFICIENCY_DESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Kunde' AS AREA,
    'Kunde' AS RULEFIELD,
    TO_VARCHAR(n.CUSTOMER_I_D) AS IDENTIFIER,
    n.name3_t AS DESCRIPTION,
    '' AS DESCRIPTION2,
    'Customer' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    TO_VARCHAR(n.COMPANY) AS COMPANY,
    'Kunde' AS FIELDNAME
  FROM norm n
  JOIN name3_suggestion s
    ON n.company_t = s.company_t
   AND n.country_t = s.country_t
   AND n.zip_t     = s.zip_t
   AND n.name3_norm = s.name3_norm
  WHERE n.name3_t <> '' AND n.name3_t <> s.suggested_value
),

-- Summary je Feld: Anteil konsistenter Zeilen (Original == Vorschlag) unter allen mit Inhalt
base_counts AS (
  SELECT
    (SELECT COUNT(*) FROM norm WHERE street_t <> '' AND street_norm <> '') AS street_rows,
    (SELECT COUNT(*) FROM norm WHERE city_t   <> '' AND city_norm   <> '') AS city_rows,
    (SELECT COUNT(*) FROM norm WHERE name1_t  <> '' AND name1_norm  <> '') AS name1_rows,
    (SELECT COUNT(*) FROM norm WHERE name2_t  <> '' AND name2_norm  <> '') AS name2_rows,
    (SELECT COUNT(*) FROM norm WHERE name3_t  <> '' AND name3_norm  <> '') AS name3_rows
  FROM DUMMY
),
consistent_counts AS (
  SELECT
    (SELECT COUNT(*) FROM norm n JOIN street_suggestion s
       ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.street_norm=s.street_norm
     WHERE n.street_t <> '' AND n.street_t = s.suggested_value) AS street_cons,
    (SELECT COUNT(*) FROM norm n JOIN city_suggestion s
       ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.city_norm=s.city_norm
     WHERE n.city_t <> '' AND n.city_t = s.suggested_value) AS city_cons,
    (SELECT COUNT(*) FROM norm n JOIN name1_suggestion s
       ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.name1_norm=s.name1_norm
     WHERE n.name1_t <> '' AND n.name1_t = s.suggested_value) AS name1_cons,
    (SELECT COUNT(*) FROM norm n JOIN name2_suggestion s
       ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.name2_norm=s.name2_norm
     WHERE n.name2_t <> '' AND n.name2_t = s.suggested_value) AS name2_cons,
    (SELECT COUNT(*) FROM norm n JOIN name3_suggestion s
       ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.name3_norm=s.name3_norm
     WHERE n.name3_t <> '' AND n.name3_t = s.suggested_value) AS name3_cons
  FROM DUMMY
),
kpi AS (
  SELECT
    CASE WHEN b.street_rows = 0 THEN 100 ELSE ROUND(100 * c.street_cons / CAST(b.street_rows AS DECIMAL(18,6)), 2) END AS street_uniformity_pct,
    CASE WHEN b.city_rows   = 0 THEN 100 ELSE ROUND(100 * c.city_cons   / CAST(b.city_rows   AS DECIMAL(18,6)), 2) END AS city_uniformity_pct,
    CASE WHEN b.name1_rows  = 0 THEN 100 ELSE ROUND(100 * c.name1_cons  / CAST(b.name1_rows  AS DECIMAL(18,6)), 2) END AS name1_uniformity_pct,
    CASE WHEN b.name2_rows  = 0 THEN 100 ELSE ROUND(100 * c.name2_cons  / CAST(b.name2_rows  AS DECIMAL(18,6)), 2) END AS name2_uniformity_pct,
    CASE WHEN b.name3_rows  = 0 THEN 100 ELSE ROUND(100 * c.name3_cons  / CAST(b.name3_rows  AS DECIMAL(18,6)), 2) END AS name3_uniformity_pct
  FROM base_counts b CROSS JOIN consistent_counts c
)

-- Ausgabe
-- 1) KPI je Feld
SELECT
  'CL0' AS RULENUMBER,
  'Address Variant Uniformity Summary' AS RULENAME,
  'STREET=' || TO_VARCHAR(street_uniformity_pct) || '%, CITY=' || TO_VARCHAR(city_uniformity_pct) ||
  '%, NAME1=' || TO_VARCHAR(name1_uniformity_pct) || '%, NAME2=' || TO_VARCHAR(name2_uniformity_pct) ||
  '%, NAME3=' || TO_VARCHAR(name3_uniformity_pct) || '%' AS DEFICIENCY_DESCRIPTION,
  '0' AS ERRORVALIDATION,
  'S_Kunde' AS AREA,
  'Kunde' AS RULEFIELD,
  '' AS IDENTIFIER,
  '' AS DESCRIPTION,
  '' AS DESCRIPTION2,
  'Customer' AS CATEGORY,
  CURRENT_DATE AS ANALYSISDATE,
  '' AS COMPANY,
  'Kunde' AS FIELDNAME
FROM kpi

UNION ALL

-- 2) Detailabweichungen je Feld (Original != Vorschlag)
SELECT * FROM street_violations
UNION ALL
SELECT * FROM city_violations
UNION ALL
SELECT * FROM name1_violations
UNION ALL
SELECT * FROM name2_violations
UNION ALL
SELECT * FROM name3_violations

ORDER BY RULENUMBER, COMPANY, IDENTIFIER
