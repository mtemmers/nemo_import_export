-- (DEFICIENCIES) TEILE — OPTIMIERTE VERSION
-- Generated: 13.03.2026 07:08:29 (Original) / Review & Fixes siehe Kommentare "-- FIX:" / "-- OPTIMIERT:"
-- Prüfungen: 15
-- Regeln: 45 (aktiv: 40, inaktiv: 5)
--
--   Block 1: PART_ARCHIVED (Archivierungsstatus) (2 aktiv / 0 inaktiv)
--   Block 2: PART_I_D (Teilenummer) (3 aktiv / 0 inaktiv)
--   Block 3: NAME1-3 (Teilebezeichnung) (3 aktiv / 0 inaktiv)
--   Block 4: PART_SEARCH_TERM (Suchbegriff) (4 aktiv / 0 inaktiv)
--   Block 5: PART_SORT_DESC (Sortierbeschreibung) (4 aktiv / 0 inaktiv)
--   Block 6: PART_GROUP (Teilegruppe) (2 aktiv / 1 inaktiv)
--   Block 7: PART_TARIFF_NUMBER (Zolltarifnummer) (2 aktiv / 1 inaktiv)
--   Block 8: PART_STORAGE_UNIT (Lagermengeneinheit - LME) (2 aktiv / 1 inaktiv)
--   Block 9: PART_B_O_M_UNIT (Stücklistenmengeneinheit - BOM_ME) (2 aktiv / 1 inaktiv)
--   Block 10: STORAGE_WEIGHT und WEIGHT_UNIT (Gewichtsangaben) (5 aktiv / 1 inaktiv)
--   Block 11: PART_CREATION_DATE (Erstellungsdatum) (4 aktiv / 0 inaktiv)
--   Block 12: PART_CREATION_USER (Erstellungsbenutzer) (1 aktiv / 0 inaktiv)
--   Block 13: PART_CHANGE_DATE (Änderungsdatum) (5 aktiv / 0 inaktiv)
--   Block 14: PART_CHANGE_USER (Änderungsbenutzer) (1 aktiv / 0 inaktiv)
--   Block 15: Kennung (wenn Sparte = 002)

WITH src AS (
    SELECT
        COMPANY,
        MASTER_DATA_SUB_TYPE,
        part_i_d,
        part_group,
        part_group_desc,
        part_a_b_c_classification,
        part_archived,
        part_b_m_e_factor,
        part_b_o_m_factor,
        part_b_o_m_formula,
        part_bom_line_type,
        part_b_o_m_unit,
        part_business_unit,
        part_business_unit_desc,
        part_change_date,
        part_change_user,
        part_creation_date,
        part_creation_user,
        part_c_r_o_warehouse,
        part_desc1,
        part_desc2,
        part_desc3,
        part_desc4,
        part_min_replenishment_time,
        part_o_i_d,
        part_origin_country,
        part_replenishment_time,
        part_search_term,
        part_selection,
        part_s_m_e_factor,
        part_sort_desc,
        part_state,
        part_storage_unit,
        part_storage_weight,
        part_supplier_replenishment,
        part_tariff_number,
        part_time_unit_replenishment,
        part_type,
        part_type_description,
        part_unit_replenishment,
        part_variant_type,
        part_variant_type_desc,
        part_weight,
        part_weight_confirmed,
        part_weight_unit,
        part_work_group,
        s_artikel_kennung,

        -- FIX: getrimmte Join-Keys als separate Spalten, damit die Original-
        -- Rohwerte (inkl. eventueller Leerzeichen) für die Qualitätsprüfungen
        -- unverändert erhalten bleiben, der JOIN aber robust gegen Whitespace ist.
        TRIM(CAST(COMPANY AS NVARCHAR(256)))  AS JOIN_COMPANY,
        TRIM(CAST(PART_I_D AS NVARCHAR(256))) AS JOIN_PART_I_D

    FROM
        $schema.$table
    WHERE
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'PART'
),

-- ----------------------------------------------------------------------------
-- CTE 2: proc_src - Verarbeitete Teile aus pa_export
-- ----------------------------------------------------------------------------
proc_src AS (
    SELECT DISTINCT
        TRIM(CAST(COMPANY AS NVARCHAR(256))) AS COMPANY,
        TRIM(CAST(PART_I_D AS NVARCHAR(256))) AS PART_I_D
    FROM
        $schema."pa_export"
    WHERE
        PART_I_D IS NOT NULL
),

-- ----------------------------------------------------------------------------
-- CTE 3: joined - Verknüpfung + Aufbau der konsolidierten Textfelder
-- ----------------------------------------------------------------------------
-- OPTIMIERT: Die teuren REPLACE_REGEXPR-Berechnungen (part_desc_full, FULL_T)
-- laufen jetzt NACH dem JOIN, also nur noch für die tatsächlich relevante
-- (meist deutlich kleinere) Teilmenge statt für alle PART-Datensätze.
-- ----------------------------------------------------------------------------
joined AS (
    SELECT
        c.*,

        REPLACE_REGEXPR(
            '\s+' IN (
                COALESCE(TRIM(c.part_desc1), '') || ' ' ||
                COALESCE(TRIM(c.part_desc2), '') || ' ' ||
                COALESCE(TRIM(c.part_desc3), '') || ' ' ||
                COALESCE(TRIM(c.part_desc4), '')
            ) WITH ' '
        ) AS part_desc_full,

        REPLACE_REGEXPR(
            '\s+' IN (
                COALESCE(TRIM(c.MASTER_DATA_SUB_TYPE), '') ||
                '|<Firma>' || COALESCE(TRIM(c.COMPANY), '') ||
                '|<Teil>' || COALESCE(TRIM(c.PART_I_D), '') ||
                '|<Teilegruppe>' || COALESCE(TRIM(c.PART_GROUP), '') ||
                '|<Zolltarifnummer>' || COALESCE(TRIM(c.PART_TARIFF_NUMBER), '') ||
                '|<Lagereinheit>' || COALESCE(TRIM(c.PART_STORAGE_UNIT), '') ||
                '|<Archiviert>' || COALESCE(TRIM(c.PART_ARCHIVED), '') ||
                '|<Teilname1>' || COALESCE(TRIM(c.PART_DESC1), '') ||
                '|<Teilname2>' || COALESCE(TRIM(c.PART_DESC2), '') ||
                '|<Teilname3>' || COALESCE(TRIM(c.PART_DESC3), '') ||
                '|<Teilname4>' || COALESCE(TRIM(c.PART_DESC4), '') ||
                '|<Sortierbeschreibung>' || COALESCE(TRIM(c.PART_SORT_DESC), '') ||
                '|<Suchbegriff>' || COALESCE(TRIM(c.PART_SEARCH_TERM), '') ||
                '|<BOM_ME>' || COALESCE(CAST(c.PART_B_O_M_UNIT AS NVARCHAR), '') ||
                '|<Lagergewicht>' || COALESCE(CAST(c.PART_STORAGE_WEIGHT AS NVARCHAR), '') ||
                '|<GewichtseinheitT>' || COALESCE(TRIM(c.PART_WEIGHT_UNIT), '')
            ) WITH ' '
        ) AS FULL_T

    FROM
        src c
        INNER JOIN proc_src p
            ON c.JOIN_COMPANY  = p.COMPANY   -- FIX: getrimmte Keys statt Rohwerte
            AND c.JOIN_PART_I_D = p.PART_I_D
),

-- ----------------------------------------------------------------------------
-- CTE 4: checks - Datenqualitätsprüfungen
-- ----------------------------------------------------------------------------
checks AS (
    SELECT
        s.*,

        (
            -- ================================================================
            -- PRÜFUNG 1: PART_ARCHIVED (Archivierungsstatus)
            -- ================================================================
            CASE
                WHEN part_archived IS NULL OR TRIM(part_archived) = ''
                    THEN '|Archivierungsstatus leer'
                WHEN UPPER(part_archived) NOT IN ('Y', 'N', 'TRUE', 'FALSE', '0', '1')
                    THEN '|Archivierungsstatus ungültig'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 2: PART_I_D (Teilenummer)
            -- ================================================================
            CASE
                WHEN part_i_d IS NULL OR TRIM(part_i_d) = ''
                    THEN '|Teilenummer leer'
                WHEN part_i_d <> TRIM(part_i_d)
                    THEN '|Teilenummer mit Leerzeichen'
                WHEN part_i_d NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i'
                    THEN '|Teilenummer keine Buchstaben/Zahlen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 3: NAME1-3 (Teilebezeichnung)
            -- ================================================================
            CASE
                WHEN part_desc_full IS NULL OR TRIM(part_desc_full) = ''
                    THEN '|Teilebezeichnung leer'
                WHEN part_desc_full NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i'
                    THEN '|Teilebezeichnung keine Buchstaben/Zahlen'
                WHEN part_desc_full LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht\s+aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Teilebezeichnung enthält ungültige Wörter'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 4: PART_SEARCH_TERM (Suchbegriff)
            -- ================================================================
            CASE
                WHEN part_search_term IS NULL OR TRIM(part_search_term) = ''
                    THEN '|Suchbegriff leer'
                WHEN part_search_term <> TRIM(part_search_term)
                    THEN '|Suchbegriff mit Leerzeichen'
                WHEN part_search_term NOT LIKE_REGEXPR '^[0-9\p{L}\s\-\.&]+$' FLAG 'i'
                    THEN '|Suchbegriff keine Buchstaben/Zahlen'
                WHEN part_search_term LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht\s+aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Suchbegriff enthält ungültige Wörter'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 5: PART_SORT_DESC (Sortierbeschreibung)
            -- ================================================================
            CASE
                WHEN part_sort_desc IS NULL OR TRIM(part_sort_desc) = ''
                    THEN '|Sortierbeschreibung leer'
                WHEN part_sort_desc <> TRIM(part_sort_desc)
                    THEN '|Sortierbeschreibung mit Leerzeichen'
                WHEN part_sort_desc NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i'
                    THEN '|Sortierbeschreibung keine Buchstaben/Zahlen'
                WHEN part_sort_desc LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht\s+aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Sortierbeschreibung enthält ungültige Wörter'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 6: PART_GROUP (Teilegruppe)
            -- FIX: redundante Bedingung "part_group <> ''" entfernt - dieser
            -- Zweig ist ohnehin nur erreichbar, wenn part_group bereits nicht
            -- leer ist (siehe vorheriges WHEN).
            -- ================================================================
            CASE
                WHEN part_group IS NULL OR TRIM(part_group) = ''
                    THEN '|Teilegruppe leer'
                WHEN part_group <> TRIM(part_group)
                    THEN '|Teilegruppe mit Leerzeichen'
                WHEN part_group NOT LIKE_REGEXPR '^[A-Z0-9_\-]+$' FLAG 'i'
                    THEN '|Teilegruppe ungültige Zeichen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 7: PART_TARIFF_NUMBER (Zolltarifnummer)
            -- ================================================================
            CASE
                WHEN part_tariff_number IS NULL OR TRIM(part_tariff_number) = ''
                    THEN '|Zolltarifnummer leer'
                WHEN part_tariff_number <> TRIM(part_tariff_number)
                    THEN '|Zolltarifnummer mit Leerzeichen'
                WHEN part_tariff_number NOT LIKE_REGEXPR '^\p{N}{6,12}$'
                    THEN '|Zolltarifnummer falsches Muster'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 8: PART_STORAGE_UNIT (Lagermengeneinheit - LME)
            -- ================================================================
            CASE
                WHEN part_storage_unit IS NULL OR TRIM(part_storage_unit) = ''
                    THEN '|Lagermengeneinheit leer'
                WHEN part_storage_unit <> TRIM(part_storage_unit)
                    THEN '|Lagermengeneinheit mit Leerzeichen'
                WHEN part_storage_unit NOT LIKE_REGEXPR '^[0-9]{1,2}$'
                    THEN '|Lagermengeneinheit falsches Muster'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 9: PART_B_O_M_UNIT (Stücklistenmengeneinheit - BOM_ME)
            -- FIX: Analog zu PART_STORAGE_UNIT / PART_WEIGHT_UNIT behandelt
            -- (gleicher Feldtyp: 1-2-stelliger Mengeneinheiten-Code). Die
            -- vorherige Prüfung "< 0" passte nicht zu einem Einheiten-Code
            -- und war inkonsistent mit den analogen Prüfungen 8 und 10.
            -- Bitte fachlich verifizieren, falls BOM_UNIT tatsächlich anders
            -- befüllt wird als STORAGE_UNIT/WEIGHT_UNIT.
            -- ================================================================
            CASE
                WHEN part_b_o_m_unit IS NULL OR TRIM(part_b_o_m_unit) = ''
                    THEN '|Stücklistenmengeneinheit leer'
                WHEN part_b_o_m_unit <> TRIM(part_b_o_m_unit)
                    THEN '|Stücklistenmengeneinheit mit Leerzeichen'
                WHEN part_b_o_m_unit NOT LIKE_REGEXPR '^[0-9]{1,2}$'
                    THEN '|Stücklistenmengeneinheit falsches Muster'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 10: STORAGE_WEIGHT und WEIGHT_UNIT (Gewichtsangaben)
            -- FIX: part_storage_weight ist ein numerisches Feld - der
            -- Leerzeichen-Vergleich "<> TRIM(...)" ergab hier keinen Sinn
            -- und wurde durch eine Negativ-Prüfung ersetzt.
            -- ================================================================
            CASE
                WHEN part_storage_weight IS NULL
                    THEN '|Lagergewicht leer'
                WHEN part_storage_weight < 0
                    THEN '|Lagergewicht negativ'
                WHEN part_weight_unit IS NULL OR TRIM(part_weight_unit) = ''
                    THEN '|Gewichtseinheit leer'
                WHEN part_weight_unit <> TRIM(part_weight_unit)
                    THEN '|Gewichtseinheit mit Leerzeichen'
                WHEN part_weight_unit NOT LIKE_REGEXPR '^[0-9]{1,2}$'
                    THEN '|Gewichtseinheit falsches Muster'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 11: PART_CREATION_DATE (Erstellungsdatum)
            -- FIX: Reihenfolge "zu alt" / "vor 1900" vertauscht - vorher war
            -- die Meldung "vor 1900" niemals erreichbar, da jedes Datum vor
            -- 1900 bereits durch die 100-Jahre-Regel abgefangen wurde.
            -- ================================================================
            CASE
                WHEN part_creation_date IS NULL
                    THEN '|Erstellungsdatum leer'
                WHEN part_creation_date > CURRENT_DATE
                    THEN '|Erstellungsdatum in Zukunft'
                WHEN part_creation_date < CAST('1900-01-01' AS DATE)
                    THEN '|Erstellungsdatum vor 1900'
                WHEN DAYS_BETWEEN(part_creation_date, CURRENT_DATE) / 365.0 > 100
                    THEN '|Erstellungsdatum zu alt'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 12: PART_CREATION_USER (Erstellungsbenutzer)
            -- ================================================================
            CASE
                WHEN part_creation_date IS NOT NULL
                    AND (part_creation_user IS NULL OR TRIM(part_creation_user) = '')
                    THEN '|Erstellungsbenutzer leer'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 13: PART_CHANGE_DATE (Änderungsdatum)
            -- FIX: siehe Prüfung 11 (Reihenfolge "vor 1900" / "zu alt").
            -- ================================================================
            CASE
                WHEN part_change_date IS NULL
                    THEN '|Änderungsdatum leer'
                WHEN part_change_date > CURRENT_DATE
                    THEN '|Änderungsdatum in Zukunft'
                WHEN part_change_date < part_creation_date
                    THEN '|Änderungsdatum < ERSTELLUNGSDATUM'
                WHEN part_change_date < CAST('1900-01-01' AS DATE)
                    THEN '|Änderungsdatum vor 1900'
                WHEN DAYS_BETWEEN(part_change_date, CURRENT_DATE) / 365.0 > 100
                    THEN '|Änderungsdatum zu alt'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 14: PART_CHANGE_USER (Änderungsbenutzer)
            -- ================================================================
            CASE
                WHEN part_change_date IS NOT NULL AND (part_change_user IS NULL OR TRIM(part_change_user) = '')
                    THEN '|Änderungsbenutzer leer'
                ELSE ''
            END ||

            -- ====================================================================
            -- PRÜFUNG 15: Kennung (wenn Sparte = 002)
            -- FIX: TRIM auf part_business_unit für robusten Vergleich.
            -- ====================================================================
            CASE
                WHEN TRIM(part_business_unit) = '002'
                    AND (s_artikel_kennung IS NULL OR TRIM(s_artikel_kennung) = '')
                    THEN '|Kennung empty'
                ELSE ''
            END

        ) AS DEFICIENCY_DESCRIPTION

    FROM
        joined s
)

-- ----------------------------------------------------------------------------
-- Hauptabfrage: Formatierung der Ergebnisse
-- ----------------------------------------------------------------------------
SELECT
    -- TOP 25
    '03'                                                                AS RULENUMBER,
    'Teile-Stammdaten Datenqualitätssicherung'                          AS RULENAME,
    deficiency_description                                              AS RULEDESCRIPTION,
    LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH ''))   AS ERROREVALUATION,
    'S_Artikel'                                                         AS AREA,
    'Teil'                                                              AS RULEFIELD,
    part_i_d                                                            AS IDENTIFIER,
    part_desc_full                                                      AS DESCRIPTION,
    FULL_T                                                              AS DESCRIPTION2,
    'Part'                                                              AS CATEGORY,
    CURRENT_DATE                                                        AS ANALYSISDATE,
    COMPANY                                                             AS COMPANY,
    'Teil'                                                              AS FIELDNAME,
    'paSystem'                                                          AS PERSON,
    (CASE
        WHEN DEFICIENCY_DESCRIPTION <> '' THEN 'check' ELSE 'ok'
    END)                                                                AS STATUS

FROM
    checks
-- WHERE DEFICIENCY_DESCRIPTION <> '' ORDER BY ERROREVALUATION DESC
