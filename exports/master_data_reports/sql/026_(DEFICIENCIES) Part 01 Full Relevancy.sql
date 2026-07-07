-- ============================================================================
-- Part Relevancy paDQM - Data Quality Check
-- ============================================================================
-- Zweck: Prüft Artikelstammdaten auf Qualitätsmängel basierend auf paDQM-
--        verarbeiteten Teilen. Identifiziert verschiedene Defizite wie
--        fehlende Pflichtfelder, ungültige Formate und logische Fehler.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- CTE 1: src - Quelldaten der Artikelstammdaten
-- ----------------------------------------------------------------------------
-- Lädt alle relevanten Felder aus der Master Data Tabelle und erstellt
-- eine konsolidierte Beschreibung aus den vier Beschreibungsfeldern
-- ----------------------------------------------------------------------------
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
        REPLACE_REGEXPR(
                        '\\s+' IN TRIM(
                                MASTER_DATA_SUB_TYPE || '|<COMPANY>' || COMPANY || '|<P_ID>' || PART_I_D || '|<P_GROUP>' || PART_GROUP || '|<P_TARIFF>' || PART_TARIFF_NUMBER || '|<P_STORAGE_UNIT>' || PART_STORAGE_UNIT || '|<P_ARCHIVED>' || PART_ARCHIVED || '|<P_DESC1>' || PART_DESC1 || '|<P_DESC2>' || PART_DESC2 || '|<P_DESC3>' || PART_DESC3 || '|<P_DESC4>' || PART_DESC4 || '|<P_SORT_DESC>' || PART_SORT_DESC || '|<P_SEARCH_TERM>' || PART_SEARCH_TERM || '|<P_BOM_UNIT>' || PART_B_O_M_UNIT || '|<P_STORAGE_WEIGHT>' || PART_STORAGE_WEIGHT || '|<P_WEIGHT_UNIT>' || PART_WEIGHT_UNIT
                        ) WITH ' '
        ) AS FULL_T,
        COMPANY,
        -- Konsolidierte Beschreibung: Verbindet alle 4 Beschreibungsfelder
        -- und entfernt mehrfache Leerzeichen
        REPLACE_REGEXPR(
            '\s+' IN (
                COALESCE(TRIM(part_desc1), '') || ' ' || 
                COALESCE(TRIM(part_desc2), '') || ' ' || 
                COALESCE(TRIM(part_desc3), '') || ' ' || 
                COALESCE(TRIM(part_desc4), '')
            ) WITH ' '
        ) AS part_desc_full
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
        
        -- Aufbau der Mängelliste: Jede Prüfung fügt bei Fehler einen
        -- Eintrag im Format '|FELDNAME Beschreibung' hinzu
        
        -- ====================================================================
        -- Prüfung: PART_I_D (Teile-Identifikation)
        -- ====================================================================
        (
            CASE
                WHEN part_i_d IS NULL OR TRIM(part_i_d) = '' 
                    THEN '|PART_ID empty'
                WHEN part_i_d <> TRIM(part_i_d) 
                    THEN '|PART_ID with whitespaces'
                WHEN part_i_d NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i' 
                    THEN '|PART_ID no letters/digits'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_GROUP (Teilegruppe)
        -- ====================================================================
        || (
            CASE
                WHEN part_group IS NULL OR TRIM(part_group) = '' 
                    THEN '|PART_GROUP empty'
                WHEN part_group <> TRIM(part_group) 
                    THEN '|PART_GROUP with whitespaces'
                WHEN part_group <> '' 
                    AND part_group NOT LIKE_REGEXPR '^[A-Z0-9_\-]+$' FLAG 'i' 
                    THEN '|PART_GROUP bad chars'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_TARIFF_NUMBER (Zolltarifnummer)
        -- Muss 6-12 Ziffern enthalten
        -- ====================================================================
        || (
            CASE
                WHEN part_tariff_number IS NULL OR TRIM(part_tariff_number) = '' 
                    THEN '|TARIFNUMBER empty'
                WHEN part_tariff_number <> TRIM(part_tariff_number) 
                    THEN '|TARIFNUMBER with whitespaces'
                WHEN part_tariff_number NOT LIKE_REGEXPR '^\p{N}{6,12}$' 
                    THEN '|TARIFNUMBER bad pattern'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_STORAGE_UNIT (Lagermengeneinheit - LME)
        -- Muss 1-2 Ziffern sein
        -- ====================================================================
        || (
            CASE
                WHEN part_storage_unit IS NULL OR TRIM(part_storage_unit) = '' 
                    THEN '|LME empty'
                WHEN part_storage_unit <> TRIM(part_storage_unit) 
                    THEN '|LME with whitespaces'
                WHEN part_storage_unit NOT LIKE_REGEXPR '^[0-9]{1,2}$' 
                    THEN '|LME wrong pattern'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_ARCHIVED (Archivierungsstatus)
        -- Erlaubte Werte: Y, N, TRUE, FALSE, 0, 1
        -- ====================================================================
        || (
            CASE
                WHEN part_archived IS NULL OR TRIM(part_archived) = '' 
                    THEN '|ARCHIVED empty'
                WHEN UPPER(part_archived) NOT IN ('Y', 'N', 'TRUE', 'FALSE', '0', '1') 
                    THEN '|ARCHIVED invalid'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: Beschreibungsfelder (part_desc_full)
        -- Prüft die konsolidierte Beschreibung auf Vollständigkeit und
        -- ungültige Schlüsselwörter (test, inaktiv, etc.)
        -- ====================================================================
        || (
            CASE
                WHEN part_desc_full IS NULL OR TRIM(part_desc_full) = '' 
                    THEN '|Partname empty'
                WHEN part_desc_full NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i' 
                    THEN '|Partname no letters/digits'
                WHEN part_desc_full LIKE_REGEXPR 
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'  
                    THEN '|Partname contains invalid words'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_SEARCH_TERM (Suchbegriff)
        -- ====================================================================
        || (
            CASE
                WHEN part_search_term IS NULL OR TRIM(part_search_term) = '' 
                    THEN '|SEARCH_TERM empty'
                WHEN part_search_term <> TRIM(part_search_term) 
                    THEN '|SEARCH_TERM with whitespaces'
                WHEN part_search_term NOT LIKE_REGEXPR '^[0-9\p{L}\s\-\.&]+$' FLAG 'i' 
                    THEN '|SEARCH_TERM no letters/digits'
                WHEN part_search_term LIKE_REGEXPR 
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'  
                    THEN '|SEARCH_TERM contains invalid words'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_SORT_DESC (Sortierbeschreibung)
        -- ====================================================================
        || (
            CASE
                WHEN part_sort_desc IS NULL OR TRIM(part_sort_desc) = '' 
                    THEN '|SORT empty'
                WHEN part_sort_desc <> TRIM(part_sort_desc) 
                    THEN '|SORT with whitespaces'
                WHEN part_sort_desc NOT LIKE_REGEXPR '.*[A-Z0-9].*' FLAG 'i' 
                    THEN '|SORT no letters/digits'
                WHEN part_sort_desc LIKE_REGEXPR 
                    '([[:<:]]|^)(test|nicht aktiv|inaktiv|inactive|gesperrt|obsolet|veraltet|ungültig|inaktiv|gesperrt|stillgelegt|außer\s+Betrieb|abgelaufen|deaktiviert|gelöscht|archiviert|nicht\s+mehr\s+gültig|historisch|ausgelaufen|beendet|geschlossen|nicht\s+mehr\s+aktiv|ersetzt|überholt|nicht\s+mehr\s+verwendet|obsolete|deprecated|inactive|invalid|expired|deactivated|disabled|deleted|archived|closed|terminated|discontinued|retired|replaced|superseded|outdated|legacy|historical|end-of-life|phased\s+out|suspended|cancelled|canceled|void)([[:>:]]|$)' FLAG 'i'  
                    THEN '|SORT contains invalid words'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_B_O_M_UNIT (Stücklistenmengeneinheit - BOM_ME)
        -- ====================================================================
        || (
            CASE
                WHEN part_b_o_m_unit IS NULL OR TRIM(part_b_o_m_unit) = '' 
                    THEN '|BOM_ME empty'
                WHEN part_b_o_m_unit <> TRIM(part_b_o_m_unit) 
                    THEN '|BOM_ME with whitespaces'
                WHEN part_b_o_m_unit < 0 
                    THEN '|BOM_ME wrong pattern'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: Gewichtsangaben (STORAGE_WEIGHT und WEIGHT_UNIT)
        -- ====================================================================
        || (
            CASE
                WHEN part_storage_weight IS NULL 
                    THEN '|STORAGE_WEIGHT empty'
                WHEN part_storage_weight <> TRIM(part_storage_weight) 
                    THEN '|STORAGE_WEIGHT with whitespaces'
                WHEN part_storage_weight < 0 
                    THEN '|STORAGE_WEIGHT negative'
                WHEN part_weight_unit IS NULL OR TRIM(part_weight_unit) = '' 
                    THEN '|WEIGHT_UNIT empty'
                WHEN part_weight_unit <> TRIM(part_weight_unit) 
                    THEN '|WEIGHT_UNIT with whitespaces'
                WHEN part_weight_unit NOT LIKE_REGEXPR '^[0-9]{1,2}$' 
                    THEN '|WEIGHT_UNIT wrong pattern'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_CREATION_DATE (Erstellungsdatum)
        -- Validiert Erstellungsdatum des Artikelstammsatzes
        -- ====================================================================
        || (
            CASE
                WHEN part_creation_date IS NULL 
                    THEN '|CREATION_DATE empty'
                WHEN part_creation_date > CURRENT_DATE 
                    THEN '|CREATION_DATE in future'
                WHEN DAYS_BETWEEN(part_creation_date, CURRENT_DATE) / 365 > 100 
                    THEN '|CREATION_DATE too old'
                WHEN part_creation_date < CAST('1900-01-01' AS DATE) 
                    THEN '|CREATION_DATE before 1900'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: Erstellungsbenutzer (nur wenn Datum vorhanden)
        -- ====================================================================
        || (
            CASE
                WHEN part_creation_date IS NOT NULL 
                    AND (part_creation_user IS NULL OR TRIM(part_creation_user) = '') 
                    THEN '|CREATION_USER empty'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: PART_CHANGE_DATE (Änderungsdatum)
        -- Validiert Änderungsdatum des Artikelstammsatzes
        -- ====================================================================
        || (
            CASE
                WHEN part_change_date IS NULL 
                    THEN '|CHANGE_DATE empty'
                WHEN part_change_date > CURRENT_DATE 
                    THEN '|CHANGE_DATE in future'
                WHEN part_change_date < part_creation_date 
                    THEN '|CHANGE_DATE < CREATION_DATE'
                WHEN DAYS_BETWEEN(part_change_date, CURRENT_DATE) / 365 > 100 
                    THEN '|CHANGE_DATE too old'
                WHEN part_change_date < CAST('1900-01-01' AS DATE) 
                    THEN '|CHANGE_DATE before 1900'
                ELSE ''
            END
        ) 
        
        -- ====================================================================
        -- Prüfung: Änderungsbenutzer (nur wenn Änderungsdatum vorhanden)
        -- ====================================================================
        || (
            CASE
                WHEN part_change_date IS NOT NULL 
                    AND (part_change_user IS NULL OR TRIM(part_change_user) = '')
                    THEN '|CHANGE_USER empty'
                ELSE ''
            END
        ) AS deficiency_description
        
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
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###TOPX###---
    'Part 01' AS RULENUMBER,
    
    -- Regelname mit Anzahl der gefundenen Probleme
    'Part Full with Relevancy Check' AS RULENAME,
    
    deficiency_description AS RULEDESCRIPTION,
    
    -- Fehlergewichtung: Anzahl der gefundenen Mängel (Anzahl der '|'-Zeichen)
    LENGTH(REPLACE_REGEXPR('[^|]' IN deficiency_description WITH '')) AS ERROREVALUATION,
    
    'S_Artikel' AS AREA,
    'Teil' AS RULEFIELD,
    part_i_d AS IDENTIFIER,
    part_desc_full AS DESCRIPTION,
    FULL_T AS DESCRIPTION2,
    'Part' AS CATEGORY,
    CURRENT_DATE AS ANALYSISDATE,
    COMPANY,
    'Teil' AS FIELDNAME,
    'paSystem' AS PERSON,
    
    -- Status: 'check' wenn Mängel vorhanden, sonst 'ok'
    CASE
        WHEN DEFICIENCY_DESCRIPTION <> '' THEN 'check' ELSE 'ok'
    END AS STATUS
    
FROM
    checks
    -- Platzhalter: Anzahl der rauszugebenden Datensätze (für Limitierung in UI)
    ---###FILTER###---
