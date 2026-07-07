WITH base AS (
  SELECT
      ADDRESS_I_D,
      CUSTOMER_I_D,
      MASTER_DATA_SUB_TYPE,
      COMPANY,
      ADDRESS_NAME, ADDRESS_NAME2, ADDRESS_NAME3,
      ADDRESS_STREET, ADDRESS_STREET_NO, ADDRESS_Z_I_P_CODE,
      ADDRESS_CITY, ADDRESS_COUNTRY,
      ADDRESS_TELEPHONE, ADDRESS_E_MAIL,
      ADDRESS_SEARCH_TERM, ADDRESS_U_R_L,
      CUSTOMER_INDUSTRY,
      CUSTOMER_CREDIT_TERMS_DESC,
      CUSTOMER_PAYMENT_METHOD,
      CUSTOMER_PRICE_GROUP,
      CUSTOMER_CHANGE_DATE,
      CUSTOMER_CHANGE_USER,
      CUSTOMER_CREATION_DATE,
      CUSTOMER_CREATION_USER,

      /* Letztes Änderungsereignis (Fallback auf Creation) */
      COALESCE(CUSTOMER_CHANGE_DATE, CUSTOMER_CREATION_DATE) AS last_change_dt,

      /* Tage seit letzter Änderung in SAP HANA: DAYS_BETWEEN */
      DAYS_BETWEEN(COALESCE(CUSTOMER_CHANGE_DATE, CUSTOMER_CREATION_DATE), CURRENT_DATE) AS days_since_change
  FROM $schema.$table
  WHERE MASTER_DATA_SUB_TYPE = 'Customer'
)
SELECT
    '4' AS RULENUMBER,
    'Customer Timeliness - Last change: ' || TO_VARCHAR(CUSTOMER_CHANGE_DATE) || ' - Createdate: ' || TO_VARCHAR(CUSTOMER_CREATION_DATE) AS RULENAME,
    CASE
      WHEN last_change_dt IS NULL            THEN 'unknown'
      WHEN days_since_change <= 365           THEN 'fresh (≤1y)'
      WHEN days_since_change <= 1095           THEN 'aging (≤3y)'
      WHEN days_since_change <= 1825          THEN 'stale (≤5y)'
      ELSE                                        'very stale (>5y)'
    END AS RULEDESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Kunde' AS AREA,
    'Kunde' AS RULEFIELD,
    CUSTOMER_I_D AS IDENTIFIER,
    TRIM(ADDRESS_NAME ||' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3) AS DESCRIPTION,
    'Days since change ' || days_since_change AS DESCRIPTION2,
    'Customer' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Kunde' AS FIELDNAME,
    CASE WHEN days_since_change > 1095 THEN 'check' ELSE 'ok' END AS STATUS
FROM base
