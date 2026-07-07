-- (DEFICIENCIES) TEILE
-- Generated: 13.03.2026 07:08:29
-- Prüfungen: 14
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
WITH src AS (
    SELECT
        COMPANY,
        MASTER_DATA_SUB_TYPE,
        part_i_d,							-- #ERP-Origin: S_Artikel.Artikel
        part_group,							-- #ERP-Origin: S_Artikel.Artikelgruppe
        part_group_desc,					-- #ERP-Origin: S_Artikel.Bezeichnung
        part_a_b_c_classification,			-- #ERP-Origin: S_Artikel.ABC_Klasse
        part_archived,						-- #ERP-Origin: S_Artikel.archiviert
        part_b_m_e_factor,					-- #ERP-Origin: S_Artikel.BME_Faktor
        part_b_o_m_factor,					-- #ERP-Origin: S_Artikel.StkFaktor
        part_b_o_m_formula,					-- #ERP-Origin: S_Artikel.StkFormel
        part_bom_line_type,					-- #ERP-Origin: S_Artikel.StkZeilenArt
        part_b_o_m_unit,					-- #ERP-Origin: S_Artikel.StkME
        part_business_unit,					-- #ERP-Origin: S_Artikel.Sparte
        part_business_unit_desc,			-- #ERP-Origin: S_Artikel.Bezeichnung
        part_change_date,					-- #ERP-Origin: S_Artikel.AenderungDatum
        part_change_user,					-- #ERP-Origin: S_Artikel.AenderungBenutzer
        part_creation_date,					-- #ERP-Origin: S_Artikel.AnlageDatum
        part_creation_user,					-- #ERP-Origin: S_Artikel.AnlageBenutzer
        part_c_r_o_warehouse,				-- #ERP-Origin: S_Artikel.KommLager
        part_desc1,							-- #ERP-Origin: S_ArtikelSpr.Bezeichnung[1]
        part_desc2,							-- #ERP-Origin: S_ArtikelSpr.Bezeichnung[2]
        part_desc3,							-- #ERP-Origin: S_ArtikelSpr.Bezeichnung[3]
        part_desc4,							-- #ERP-Origin: S_ArtikelSpr.Bezeichnung[4]
        part_min_replenishment_time,		-- #ERP-Origin: S_Artikel.WBZFaktor
        part_o_i_d,							-- #ERP-Origin: S_Artikel.S_Artikel_Obj
        part_origin_country,				-- #ERP-Origin: S_Artikel.Ursprungsland
        part_replenishment_time,			-- #ERP-Origin: S_Artikel.WBZ
        part_search_term,					-- #ERP-Origin: S_Artikel.Suchbegriff
        part_selection,						-- #ERP-Origin: S_Artikel.Selektion
        part_s_m_e_factor,					-- #ERP-Origin: S_Artikel.SME_Faktor
        part_sort_desc,						-- #ERP-Origin: S_Artikel.SortBezeichnung
        part_state,							-- #ERP-Origin: S_Artikel.Bundesland
        part_storage_unit,					-- #ERP-Origin: S_Artikel.LagerME
        part_storage_weight,				-- #ERP-Origin: S_Artikel.LagerGewicht
        part_supplier_replenishment,		-- #ERP-Origin: S_Artikel.WBZ_Lieferant
        part_tariff_number,					-- #ERP-Origin: S_Artikel.Zolltarifnummer
        part_time_unit_replenishment,		-- #ERP-Origin: S_Artikel.ZeiteinheitWBZ
        part_type,							-- #ERP-Origin: S_Artikel.ArtikelArt
        part_type_description,				-- #ERP-Origin: S_Artikel.Bezeichnung
        part_unit_replenishment,			-- #ERP-Origin: S_Artikel.ZeiteinheitWBZ
        part_variant_type,					-- #ERP-Origin: S_Artikel.ArtVarTyp
        part_variant_type_desc,				-- #ERP-Origin: S_ArtVarTypSpr.Bezeichnung
        part_weight,						-- #ERP-Origin: S_Artikel.Gewicht
        part_weight_confirmed,				-- #ERP-Origin: S_Artikel.GewichtBestaetigt
        part_weight_unit,					-- #ERP-Origin: S_Artikel.GewichtME
        part_work_group,					-- #ERP-Origin: S_Artikel.VerteilerGruppe
        -- Konsolidierte Beschreibung: Verbindet alle 4 Beschreibungsfelder
        -- und entfernt mehrfache Leerzeichen
        REPLACE_REGEXPR(
            '\s+' IN (
                COALESCE(TRIM(part_desc1), '') || ' ' || 
                COALESCE(TRIM(part_desc2), '') || ' ' || 
                COALESCE(TRIM(part_desc3), '') || ' ' || 
                COALESCE(TRIM(part_desc4), '')
            ) WITH ' '
        ) AS part_desc_full,
        -- FULL_T aufgebaut wie part_desc_full
        REPLACE_REGEXPR(
            '\s+' IN (
                COALESCE(TRIM(MASTER_DATA_SUB_TYPE), '') || 
                '|<Firma>' || COALESCE(TRIM(COMPANY), '') || 
                '|<Teil>' || COALESCE(TRIM(PART_I_D), '') || 
                '|<Teilegruppe>' || COALESCE(TRIM(PART_GROUP), '') || 
                '|<Zolltarifnummer>' || COALESCE(TRIM(PART_TARIFF_NUMBER), '') || 
                '|<Lagereinheit>' || COALESCE(TRIM(PART_STORAGE_UNIT), '') || 
                '|<Archiviert>' || COALESCE(TRIM(PART_ARCHIVED), '') || 
                '|<Teilname1>' || COALESCE(TRIM(PART_DESC1), '') || 
                '|<Teilname2>' || COALESCE(TRIM(PART_DESC2), '') || 
                '|<Teilname3>' || COALESCE(TRIM(PART_DESC3), '') || 
                '|<Teilname4>' || COALESCE(TRIM(PART_DESC4), '') || 
                '|<Sortierbeschreibung>' || COALESCE(TRIM(PART_SORT_DESC), '') || 
                '|<Suchbegriff>' || COALESCE(TRIM(PART_SEARCH_TERM), '') || 
                '|<BOM_ME>' || COALESCE(CAST(PART_B_O_M_UNIT AS NVARCHAR), '') || 
                '|<Lagergewicht>' || COALESCE(CAST(PART_STORAGE_WEIGHT AS NVARCHAR), '') || 
                '|<GewichtseinheitT>' || COALESCE(TRIM(PART_WEIGHT_UNIT), '')
            ) WITH ' '
        ) AS FULL_T
    FROM
        $schema.$table
    WHERE
        UPPER(TRIM(MASTER_DATA_SUB_TYPE)) = 'PART'
),

-- ----------------------------------------------------------------------------
-- CTE 2: proc_src - Verarbeitete Teile aus pa_export
-- ----------------------------------------------------------------------------
-- Filtert die Teile, die bereits im paDQM-System verarbeitet wurden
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
-- CTE 3: joined - Verknüpfung von Stammdaten mit verarbeiteten Teilen
-- ----------------------------------------------------------------------------
-- Reduziert die Datenmenge auf nur die relevanten, bereits verarbeiteten Teile
-- ----------------------------------------------------------------------------
joined AS (
    SELECT
        c.*
    FROM
        src c
        INNER JOIN proc_src p 
            ON c.COMPANY = p.COMPANY
            AND c.PART_I_D = p.PART_I_D
),

-- ----------------------------------------------------------------------------
-- CTE 4: checks - Datenqualitätsprüfungen
-- ----------------------------------------------------------------------------
-- Führt umfassende Validierungen durch und erstellt eine Liste aller
-- gefundenen Mängel als konkatenierte Zeichenkette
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
            -- Vollständigkeit, Einzigartigkeit, Gültigkeit, Konsistenz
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
            -- Prüft die Teilebezeichnung auf Vollständigkeit, Gültigkeit, Konsistenz
            -- ================================================================
            CASE
                WHEN part_desc_full IS NULL OR TRIM(part_desc_full) = ''
                    THEN '|Teilebezeichnung leer'
                WHEN part_desc_full NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i'
                    THEN '|Teilebezeichnung keine Buchstaben/Zahlen'
                WHEN part_desc_full LIKE_REGEXPR
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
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
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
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
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'
                    THEN '|Sortierbeschreibung enthält ungültige Wörter'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 6: PART_GROUP (Teilegruppe)
            -- Validiert die Klassifizierung des Teils in Gruppen
            -- ================================================================
            CASE
                WHEN part_group IS NULL OR TRIM(part_group) = ''
                    THEN '|Teilegruppe leer'
                WHEN part_group <> TRIM(part_group)
                    THEN '|Teilegruppe mit Leerzeichen'
                WHEN part_group <> ''
                    AND part_group NOT LIKE_REGEXPR '^[A-Z0-9_\-]+$' FLAG 'i'
                    THEN '' --'|Teilegruppe ungültige Zeichen'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 7: PART_TARIFF_NUMBER (Zolltarifnummer)
            -- Validiert die Zolltarifnummer
            -- ================================================================
            CASE
                WHEN part_tariff_number IS NULL OR TRIM(part_tariff_number) = ''
                    THEN '' --'|Zolltarifnummer leer'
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
                    THEN '' --'|Lagermengeneinheit falsches Muster'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 9: PART_B_O_M_UNIT (Stücklistenmengeneinheit - BOM_ME)
            -- ================================================================
            CASE
                WHEN part_b_o_m_unit IS NULL OR TRIM(part_b_o_m_unit) = ''
                    THEN '|Stücklistenmengeneinheit leer'
                WHEN part_b_o_m_unit <> TRIM(part_b_o_m_unit)
                    THEN '|Stücklistenmengeneinheit mit Leerzeichen'
                WHEN part_b_o_m_unit < 0
                    THEN '' --'|Stücklistenmengeneinheit falsches Muster'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 10: STORAGE_WEIGHT und WEIGHT_UNIT (Gewichtsangaben)
            -- ================================================================
            CASE
                WHEN part_storage_weight IS NULL
                    THEN '|Lagergewicht leer'
                WHEN part_storage_weight <> TRIM(part_storage_weight)
                    THEN '|Lagergewicht mit Leerzeichen'
                WHEN part_storage_weight < 0
                    THEN '|Lagergewicht negativ'
                WHEN part_weight_unit IS NULL OR TRIM(part_weight_unit) = ''
                    THEN '|Gewichtseinheit leer'
                WHEN part_weight_unit <> TRIM(part_weight_unit)
                    THEN '|Gewichtseinheit mit Leerzeichen'
                WHEN part_weight_unit NOT LIKE_REGEXPR '^[0-9]{1,2}$'
                    THEN '' --'|Gewichtseinheit falsches Muster'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 11: PART_CREATION_DATE (Erstellungsdatum)
            -- Validiert Erstellungsdatum des Artikelstammsatzes
            -- ================================================================
            CASE
                WHEN part_creation_date IS NULL
                    THEN '|Erstellungsdatum leer'
                WHEN part_creation_date > CURRENT_DATE
                    THEN '|Erstellungsdatum in Zukunft'
                WHEN DAYS_BETWEEN(part_creation_date, CURRENT_DATE) / 365 > 100
                    THEN '|Erstellungsdatum zu alt'
                WHEN part_creation_date < CAST('1900-01-01' AS DATE)
                    THEN '|Erstellungsdatum vor 1900'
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
            -- Validiert Änderungsdatum des Artikelstammsatzes
            -- ================================================================
            CASE
                WHEN part_change_date IS NULL
                    THEN '|Änderungsdatum leer'
                WHEN part_change_date > CURRENT_DATE
                    THEN '|Änderungsdatum in Zukunft'
                WHEN part_change_date < part_creation_date
                    THEN '|Änderungsdatum < ERSTELLUNGSDATUM'
                WHEN DAYS_BETWEEN(part_change_date, CURRENT_DATE) / 365 > 100
                    THEN '|Änderungsdatum zu alt'
                WHEN part_change_date < CAST('1900-01-01' AS DATE)
                    THEN '|Änderungsdatum vor 1900'
                ELSE ''
            END ||

            -- ================================================================
            -- PRÜFUNG 14: PART_CHANGE_USER (Änderungsbenutzer)
            -- ================================================================
            CASE
                WHEN part_change_date IS NOT NULL AND (part_change_user IS NULL OR TRIM(part_change_user) = '')
                    THEN '|Änderungsbenutzer leer'
                ELSE ''
            END
        ) AS DEFICIENCY_DESCRIPTION
        
    FROM
        joined s
)

-- ----------------------------------------------------------------------------
-- Hauptabfrage: Formatierung der Ergebnisse
-- ----------------------------------------------------------------------------
-- Erstellt die finale Ausgabe mit allen notwendigen Metadaten für das
-- Data Quality Management System
-- ----------------------------------------------------------------------------
SELECT
    -- Kommentieren Sie die folgende Zeile aus, um alle Datensätze anzuzeigen
    TOP 25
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
-- Kommentieren Sie die folgende Zeile aus, um alle Datensätze anzuzeigen
WHERE DEFICIENCY_DESCRIPTION <> '' ORDER BY ERROREVALUATION DESC
