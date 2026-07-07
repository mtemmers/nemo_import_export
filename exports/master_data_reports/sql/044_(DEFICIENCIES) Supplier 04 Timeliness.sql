WITH base AS (
  SELECT
      ADDRESS_I_D,
      SUPPLIER_I_D,
      MASTER_DATA_SUB_TYPE,
      COMPANY,
      ADDRESS_NAME, ADDRESS_NAME2, ADDRESS_NAME3,
      ADDRESS_STREET, ADDRESS_STREET_NO, ADDRESS_Z_I_P_CODE,
      ADDRESS_CITY, ADDRESS_COUNTRY,
      ADDRESS_TELEPHONE, ADDRESS_E_MAIL,
      ADDRESS_SEARCH_TERM, ADDRESS_U_R_L,

      /* optionale Supplier-Infos – falls vorhanden */
      SUPPLIER_INDUSTRY,
      SUPPLIER_CREDIT_TERMS_DESC,
      SUPPLIER_PAYMENT_METHOD,

      /* Zeit-/User-Felder */
      SUPPLIER_CHANGE_DATE,
      SUPPLIER_CHANGE_USER,
      SUPPLIER_CREATION_DATE,
      SUPPLIER_CREATION_USER,

      /* Letztes Änderungsereignis (Fallback auf Creation) */
      COALESCE(SUPPLIER_CHANGE_DATE, SUPPLIER_CREATION_DATE) AS last_change_dt,

      /* Tage seit letzter Änderung in SAP HANA: DAYS_BETWEEN */
      DAYS_BETWEEN(COALESCE(SUPPLIER_CHANGE_DATE, SUPPLIER_CREATION_DATE), CURRENT_DATE) AS days_since_change
  FROM $schema.$table
  WHERE MASTER_DATA_SUB_TYPE = 'Supplier'
)
SELECT
    '4' AS RULENUMBER,
    'Supplier Timeliness - Last change: ' || TO_VARCHAR(SUPPLIER_CHANGE_DATE) || ' - Createdate: ' || TO_VARCHAR(SUPPLIER_CREATION_DATE) AS RULENAME,
    CASE
      WHEN last_change_dt IS NULL          THEN 'unknown'
      WHEN days_since_change <= 365        THEN 'fresh (≤1y)'
      WHEN days_since_change <= 1095       THEN 'aging (≤3y)'
      WHEN days_since_change <= 1825       THEN 'stale (≤5y)'
      ELSE                                      'very stale (>5y)'
    END AS RULEDESCRIPTION,
    '100' AS ERRORVALIDATION,
    'S_Lieferant' AS AREA,
    'Lieferant'   AS RULEFIELD,
    SUPPLIER_I_D  AS IDENTIFIER,
    TRIM(ADDRESS_NAME || ' ' || ADDRESS_NAME2 || ' ' || ADDRESS_NAME3) AS DESCRIPTION,
    'Days since change ' || days_since_change AS DESCRIPTION2,
    'Supplier' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Lieferant' AS FIELDNAME,
    CASE WHEN days_since_change > 1095 THEN 'check' ELSE 'ok' END AS STATUS
FROM base
