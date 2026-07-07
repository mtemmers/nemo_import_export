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
base AS (
  SELECT
    s.*,
    COALESCE(TRIM(ADDRESS_NAME),  '') AS name1_t,
    COALESCE(TRIM(ADDRESS_NAME2), '') AS name2_t,
    COALESCE(TRIM(ADDRESS_NAME3), '') AS name3_t,
    COALESCE(TRIM(ADDRESS_STREET),    '') AS street_t,
    COALESCE(TRIM(ADDRESS_STREET_NO), '') AS street_no_t,
    COALESCE(TRIM(ADDRESS_Z_I_P_CODE),'') AS zip_t,
    COALESCE(TRIM(ADDRESS_CITY),      '') AS city_t,
    COALESCE(TRIM(ADDRESS_COUNTRY),   '') AS country_t,
    COALESCE(TRIM(ADDRESS_E_MAIL),    '') AS email_t,
    COALESCE(TRIM(ADDRESS_SEARCH_TERM),'') AS search_t,
    COALESCE(TRIM(ADDRESS_U_R_L),     '') AS url_t,
    CUSTOMER_CHANGE_DATE  AS chg_dt,
    COALESCE(TRIM(CUSTOMER_CHANGE_USER),  '') AS chg_user_t,
    CUSTOMER_CREATION_DATE AS crt_dt,
    COALESCE(TRIM(CUSTOMER_CREATION_USER),'') AS crt_user_t,
    REPLACE_REGEXPR('\s+' IN (
      TRIM(COALESCE(ADDRESS_NAME,'')) ||
      CASE WHEN TRIM(COALESCE(ADDRESS_NAME2,'')) <> '' THEN ' ' || TRIM(ADDRESS_NAME2) ELSE '' END ||
      CASE WHEN TRIM(COALESCE(ADDRESS_NAME3,'')) <> '' THEN ' ' || TRIM(ADDRESS_NAME3) ELSE '' END ||
      ', ' || TRIM(COALESCE(ADDRESS_STREET,'')) ||
      CASE WHEN TRIM(COALESCE(ADDRESS_STREET_NO,'')) <> '' THEN ' ' || TRIM(ADDRESS_STREET_NO) ELSE '' END ||
      ', ' || TRIM(COALESCE(ADDRESS_Z_I_P_CODE,'')) ||
      CASE WHEN TRIM(COALESCE(ADDRESS_CITY,'')) <> '' THEN ' ' || TRIM(ADDRESS_CITY) ELSE '' END ||
      ', ' || TRIM(COALESCE(ADDRESS_COUNTRY,''))
    ) WITH ' ') AS addr_display
  FROM src s
),
checks_row AS (
  SELECT
    b.*,
    (
      CASE WHEN UPPER(MASTER_DATA_SUB_TYPE) <> 'CUSTOMER' THEN '|SUBTYPE not CUSTOMER' ELSE '' END
    ) || (
      CASE
        WHEN country_t = 'NL' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{4}[[:space:]]?[A-Za-z]{2}$' THEN '|ZIP pattern <> NL'
        WHEN country_t = 'PL' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{2}-?[[:digit:]]{3}$' THEN '|ZIP pattern <> PL'
        WHEN country_t = 'PT' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{4}-?[[:digit:]]{3}$' THEN '|ZIP pattern <> PT'
        WHEN country_t = 'GB' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[A-Za-z]{1,2}[[:digit:]][A-Za-z0-9]?[[:space:]]?[[:digit:]][A-Za-z]{2}$' THEN '|ZIP pattern <> GB'
        WHEN country_t = 'CA' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[A-Za-z][[:digit:]][A-Za-z][[:space:]]?[[:digit:]][A-Za-z][[:digit:]]$' THEN '|ZIP pattern <> CA'
        WHEN country_t = 'JP' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{3}-?[[:digit:]]{4}$' THEN '|ZIP pattern <> JP'
        WHEN country_t = 'TW' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{3}([[:digit:]]{2})?$' THEN '|ZIP pattern <> TW'
        WHEN country_t = 'BR' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^([[:digit:]]{8}|[[:digit:]]{5}-[[:digit:]]{3})$' THEN '|ZIP pattern <> BR'
        WHEN country_t = 'IE' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[A-Za-z][0-9A-Za-z][0-9A-Za-z][[:space:]]?[0-9A-Za-z]{4}$' THEN '|ZIP pattern <> IE'
        WHEN country_t = 'AR' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^([A-Za-z][[:digit:]]{4}[A-Za-z]{3}|[[:digit:]]{4})$' THEN '|ZIP pattern <> AR'
        WHEN country_t IN ('DE','ES','FR','IT','US','MX','MA','DZ','EG','GR','TR','UA','TH','MY','PH','PE','JO','SA','TN','MK','GT','HN','NI','SV','CR','PA','VE','GE','LT','LV') AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{5}$' THEN '|ZIP 5d expected'
        WHEN country_t IN ('AT','CH','DK','NO','SE','BE','LU','LI','IS','AU','BA','ME','MM','KH','LA','NP') AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{4}$' THEN '|ZIP 4d expected'
        WHEN country_t IN ('RU','CN','IN','KZ','KG','UZ','TJ','TM','VN','BY','SG','CO','CL') AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{6}$' THEN '|ZIP 6d expected'
        WHEN country_t IN ('IR') AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{7}$' THEN '|ZIP 7d expected'
        WHEN country_t IN ('IS') AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{3}$' THEN '|ZIP 3d expected'
        WHEN country_t = 'CZ' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{3}[[:space:]]?[[:digit:]]{2}$' THEN '|ZIP pattern <> CZ'
        WHEN country_t = 'SK' AND zip_t <> '' AND zip_t NOT LIKE_REGEXPR '^[[:digit:]]{3}[[:space:]]?[[:digit:]]{2}$' THEN '|ZIP pattern <> SK'
        ELSE ''
      END
    ) || (
      CASE WHEN street_t <> '' AND street_no_t = '' THEN '|STREET_NO missing for STREET' ELSE '' END
    ) || (
      CASE WHEN city_t <> '' AND street_t <> '' AND UPPER(city_t) = UPPER(street_t) THEN '|CITY equals STREET' ELSE '' END
    ) || (
      CASE WHEN country_t <> '' AND country_t NOT LIKE_REGEXPR '^[A-Z]{2}$' THEN '|COUNTRY not ISO-2 uppercase' ELSE '' END
    ) || (
      CASE WHEN COALESCE(TRIM(TO_VARCHAR(ADDRESS_TELEPHONE)),'') <> '' AND TO_VARCHAR(ADDRESS_TELEPHONE) NOT LIKE_REGEXPR '^\+[[:digit:]][[:digit:]\s\-()]*$' THEN '|TELEPHONE no intl format' ELSE '' END
    ) || (
      CASE WHEN email_t <> '' AND email_t NOT LIKE_REGEXPR '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' THEN '|EMAIL bad pattern' ELSE '' END
    ) || (
      CASE WHEN url_t <> '' AND url_t NOT LIKE_REGEXPR '^(https?://).+' THEN '|URL missing scheme' ELSE '' END
    ) || (
      CASE WHEN crt_dt IS NOT NULL AND chg_dt IS NOT NULL AND chg_dt < crt_dt THEN '|CHANGE_DATE before CREATE_DATE' ELSE '' END
    ) || (
      CASE WHEN crt_dt IS NOT NULL AND TRIM(crt_user_t) = '' THEN '|CREATION_USER empty' ELSE '' END
    ) || (
      CASE WHEN chg_dt IS NOT NULL AND TRIM(chg_user_t) = '' THEN '|CHANGE_USER empty' ELSE '' END
    ) AS deficiency_description
  FROM base b
),
id_dups AS (
  SELECT COMPANY, CUSTOMER_I_D, COUNT(*) AS cnt
  FROM base
  GROUP BY COMPANY, CUSTOMER_I_D
  HAVING COUNT(*) > 1
),
checks_dups AS (
  SELECT b.*, '|DUPLICATE CUSTOMER_I_D within COMPANY (cnt=' || TO_VARCHAR(d.cnt) || ')' AS deficiency_description
  FROM base b
  JOIN id_dups d
    ON b.COMPANY = d.COMPANY AND b.CUSTOMER_I_D = d.CUSTOMER_I_D
),
unioned AS (
  SELECT * FROM checks_row WHERE deficiency_description <> ''
  UNION ALL
  SELECT * FROM checks_dups
)
SELECT
  '6' AS RULENUMBER,
  'Customer Consistency' AS RULENAME,
  deficiency_description AS RULEDESCRIPTION,
  '100' AS ERRORVALIDATION,
  'S_Kunde' AS AREA,
  'Kunde' AS RULEFIELD,
  CUSTOMER_I_D AS IDENTIFIER,
  addr_display AS DESCRIPTION,
  '' AS DESCRIPTION2,
  'Customer' AS CATEGORY,
  CURRENT_DATE AS ANALYSISDATE,
  COMPANY,
  'Kunde' AS FIELDNAME,
  (CASE WHEN deficiency_description <> '' THEN 'check' ELSE 'ok' END) AS STATUS
FROM unioned
ORDER BY COMPANY, IDENTIFIER
