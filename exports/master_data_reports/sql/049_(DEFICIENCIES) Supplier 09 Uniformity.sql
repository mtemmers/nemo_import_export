-- Data Quality Rule Set: Variant Clustering & Suggestion for Address Fields (SAP HANA)
-- Ziel: Schreibweisen von STREET / CITY / NAME1-3 clustern und je Cluster den häufigsten Wert vorschlagen
-- Variante: SUPPLIER

WITH src AS (
  SELECT
      ADDRESS_I_D,
      SUPPLIER_I_D,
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
      SUPPLIER_INDUSTRY,
      SUPPLIER_CREDIT_TERMS_DESC,
      SUPPLIER_PAYMENT_METHOD,
      SUPPLIER_CHANGE_DATE,
      SUPPLIER_CHANGE_USER,
      SUPPLIER_CREATION_DATE,
      SUPPLIER_CREATION_USER
  FROM $schema.$table
  WHERE UPPER(MASTER_DATA_SUB_TYPE) = 'SUPPLIER'
),

-- Normalisierung
base AS (
  SELECT
    s.*,
    -- Trim
    TRIM(COALESCE(ADDRESS_STREET,'')) AS street_t,
    TRIM(COALESCE(ADDRESS_CITY  ,'')) AS city_t,
    TRIM(COALESCE(NULLIF(ADDRESS_NAME,''),NULLIF(ADDRESS_NAME2,''),ADDRESS_NAME3,'')) AS name_t,

    UPPER(TRIM(COALESCE(COMPANY,''))) AS company_t,
    UPPER(TRIM(COALESCE(ADDRESS_COUNTRY,''))) AS country_t,
    REPLACE_REGEXPR('[^0-9]' IN TRIM(TO_VARCHAR(ADDRESS_Z_I_P_CODE)) WITH '') AS zip_t,

    -- Uppercase + Umlaut
    REPLACE(REPLACE(REPLACE(REPLACE(UPPER(TRIM(COALESCE(ADDRESS_STREET,''))),'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS') AS street_upper,
    REPLACE(REPLACE(REPLACE(REPLACE(UPPER(TRIM(COALESCE(ADDRESS_CITY  ,''))),'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS') AS city_upper,
    REPLACE(REPLACE(REPLACE(REPLACE(UPPER(TRIM(COALESCE(NULLIF(ADDRESS_NAME,''),NULLIF(ADDRESS_NAME2,''),ADDRESS_NAME3,''))),'Ä','AE'),'Ö','OE'),'Ü','UE'),'ß','SS') AS name_upper
  FROM src s
),

-- Nur A-Z0-9
norm AS (
  SELECT
    b.*,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.street_upper WITH '') AS street_norm,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.city_upper   WITH '') AS city_norm,
    REPLACE_REGEXPR('[^A-Z0-9]' IN b.name_upper   WITH '') AS name_norm
  FROM base b
),


street_counts AS (
  SELECT company_t,country_t,zip_t,street_norm,street_t AS original_value,
         COUNT(*) AS cnt, MIN(street_t) AS min_val
  FROM norm
  WHERE street_t <> '' AND street_norm <> ''
  GROUP BY company_t,country_t,zip_t,street_norm,street_t
),
street_ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY company_t,country_t,zip_t,street_norm ORDER BY cnt DESC,min_val ASC) AS rnk
  FROM street_counts
),
street_suggestion AS (
  SELECT company_t,country_t,zip_t,street_norm,original_value AS suggested_value,cnt AS suggested_count
  FROM street_ranked WHERE rnk=1
),

city_counts AS (
  SELECT company_t,country_t,zip_t,city_norm,city_t AS original_value,
         COUNT(*) AS cnt, MIN(city_t) AS min_val
  FROM norm
  WHERE city_t <> '' AND city_norm <> ''
  GROUP BY company_t,country_t,zip_t,city_norm,city_t
),
city_ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY company_t,country_t,zip_t,city_norm ORDER BY cnt DESC,min_val ASC) AS rnk
  FROM city_counts
),
city_suggestion AS (
  SELECT company_t,country_t,zip_t,city_norm,original_value AS suggested_value,cnt AS suggested_count
  FROM city_ranked WHERE rnk=1
),

name_counts AS (
  SELECT company_t,country_t,zip_t,name_norm,name_t AS original_value,
         COUNT(*) AS cnt, MIN(name_t) AS min_val
  FROM norm
  WHERE name_t <> '' AND name_norm <> ''
  GROUP BY company_t,country_t,zip_t,name_norm,name_t
),
name_ranked AS (
  SELECT *, ROW_NUMBER() OVER (PARTITION BY company_t,country_t,zip_t,name_norm ORDER BY cnt DESC,min_val ASC) AS rnk
  FROM name_counts
),
name_suggestion AS (
  SELECT company_t,country_t,zip_t,name_norm,original_value AS suggested_value,cnt AS suggested_count
  FROM name_ranked WHERE rnk=1
),


street_violations AS (
  SELECT 'V_STREET' AS RULENUMBER,'Variant Street Cluster' AS RULENAME,
         'Cluster='||n.company_t||'|'||n.country_t||'|'||n.zip_t||'|'||n.street_norm||
         ' -> suggested="'||s.suggested_value||'" (freq='||TO_VARCHAR(s.suggested_count)||')' AS DEFICIENCY_DESCRIPTION,
         '100' AS ERRORVALIDATION,'S_Lieferant' AS AREA,'Lieferant' AS RULEFIELD,
         TO_VARCHAR(n.SUPPLIER_I_D) AS IDENTIFIER,n.street_t AS DESCRIPTION,'' AS DESCRIPTION2,
         'Supplier' AS CATEGORY,CURRENT_DATE AS ANALYSISDATE,TO_VARCHAR(n.COMPANY) AS COMPANY,'Lieferant' AS FIELDNAME
  FROM norm n JOIN street_suggestion s
    ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.street_norm=s.street_norm
  WHERE n.street_t<>'' AND n.street_t<>s.suggested_value
),
city_violations AS (
  SELECT 'V_CITY' AS RULENUMBER,'Variant City Cluster' AS RULENAME,
         'Cluster='||n.company_t||'|'||n.country_t||'|'||n.zip_t||'|'||n.city_norm||
         ' -> suggested="'||s.suggested_value||'" (freq='||TO_VARCHAR(s.suggested_count)||')' AS DEFICIENCY_DESCRIPTION,
         '100' AS ERRORVALIDATION,'S_Lieferant' AS AREA,'Lieferant' AS RULEFIELD,
         TO_VARCHAR(n.SUPPLIER_I_D) AS IDENTIFIER,n.city_t AS DESCRIPTION,'' AS DESCRIPTION2,
         'Supplier' AS CATEGORY,CURRENT_DATE AS ANALYSISDATE,TO_VARCHAR(n.COMPANY) AS COMPANY,'Lieferant' AS FIELDNAME
  FROM norm n JOIN city_suggestion s
    ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.city_norm=s.city_norm
  WHERE n.city_t<>'' AND n.city_t<>s.suggested_value
),
name_violations AS (
  SELECT 'V_NAME' AS RULENUMBER,'Variant Name Cluster' AS RULENAME,
         'Cluster='||n.company_t||'|'||n.country_t||'|'||n.zip_t||'|'||n.name_norm||
         ' -> suggested="'||s.suggested_value||'" (freq='||TO_VARCHAR(s.suggested_count)||')' AS DEFICIENCY_DESCRIPTION,
         '100' AS ERRORVALIDATION,'S_Lieferant' AS AREA,'Lieferant' AS RULEFIELD,
         TO_VARCHAR(n.SUPPLIER_I_D) AS IDENTIFIER,n.name_t AS DESCRIPTION,'' AS DESCRIPTION2,
         'Supplier' AS CATEGORY,CURRENT_DATE AS ANALYSISDATE,TO_VARCHAR(n.COMPANY) AS COMPANY,'Lieferant' AS FIELDNAME
  FROM norm n JOIN name_suggestion s
    ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.name_norm=s.name_norm
  WHERE n.name_t<>'' AND n.name_t<>s.suggested_value
),


base_counts AS (
  SELECT
    (SELECT COUNT(*) FROM norm WHERE street_t<>'' AND street_norm<>'') AS street_rows,
    (SELECT COUNT(*) FROM norm WHERE city_t  <>'' AND city_norm  <>'') AS city_rows,
    (SELECT COUNT(*) FROM norm WHERE name_t  <>'' AND name_norm  <>'') AS name_rows
  FROM DUMMY
),
consistent_counts AS (
  SELECT
    (SELECT COUNT(*) FROM norm n JOIN street_suggestion s
      ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.street_norm=s.street_norm
     WHERE n.street_t=s.suggested_value) AS street_cons,
    (SELECT COUNT(*) FROM norm n JOIN city_suggestion s
      ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.city_norm=s.city_norm
     WHERE n.city_t=s.suggested_value) AS city_cons,
    (SELECT COUNT(*) FROM norm n JOIN name_suggestion s
      ON n.company_t=s.company_t AND n.country_t=s.country_t AND n.zip_t=s.zip_t AND n.name_norm=s.name_norm
     WHERE n.name_t=s.suggested_value) AS name_cons
  FROM DUMMY
),
kpi AS (
  SELECT
    CASE WHEN b.street_rows=0 THEN 100 ELSE ROUND(100*c.street_cons/CAST(b.street_rows AS DECIMAL(18,6)),2) END AS street_uniformity_pct,
    CASE WHEN b.city_rows  =0 THEN 100 ELSE ROUND(100*c.city_cons  /CAST(b.city_rows   AS DECIMAL(18,6)),2) END AS city_uniformity_pct,
    CASE WHEN b.name_rows  =0 THEN 100 ELSE ROUND(100*c.name_cons  /CAST(b.name_rows   AS DECIMAL(18,6)),2) END AS name_uniformity_pct
  FROM base_counts b CROSS JOIN consistent_counts c
)

-- Ausgabe
SELECT
  'CL0' AS RULENUMBER,'Address Variant Uniformity Summary' AS RULENAME,
  'STREET='||TO_VARCHAR(street_uniformity_pct)||'%, CITY='||TO_VARCHAR(city_uniformity_pct)||
  '%, NAME='||TO_VARCHAR(name_uniformity_pct)||'%' AS DEFICIENCY_DESCRIPTION,
  '0' AS ERRORVALIDATION,'S_Lieferant' AS AREA,'Lieferant' AS RULEFIELD,
  '' AS IDENTIFIER,'' AS DESCRIPTION,'' AS DESCRIPTION2,
  'Supplier' AS CATEGORY,CURRENT_DATE AS ANALYSISDATE,'' AS COMPANY,'Lieferant' AS FIELDNAME
FROM kpi

UNION ALL
SELECT * FROM street_violations
UNION ALL
SELECT * FROM city_violations
UNION ALL
SELECT * FROM name_violations

ORDER BY RULENUMBER, COMPANY, IDENTIFIER
