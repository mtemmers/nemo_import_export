# NEMO Import / Export

Dieses Projekt enthaelt `nemo_import_export.py`, ein kleines CLI-Skript zum Anzeigen und Auslesen von NEMO Reports aus dem Projekt `Master Data`.

## Python-Umgebung einrichten

Empfohlen ist eine Conda-Umgebung namens `nemo_import_export`.

```powershell
conda create -n nemo_import_export python=3.12
conda activate nemo_import_export
python -m pip install --upgrade pip
python -m pip install nemo_library pandas
```

Falls die Umgebung bereits existiert:

```powershell
conda activate nemo_import_export
```

Direkter Aufruf ohne vorheriges Aktivieren:

```powershell
& "C:\Users\temmers_m\.conda\envs\nemo_import_export\python.exe" nemo_import_export.py --help
```

## Config-Datei

Mit `-c` kann eine konkrete `.ini` Datei angegeben werden:

```powershell
python nemo_import_export.py -c config_gmt.ini --showreports
```

Ohne `-c` sucht das Skript automatisch nach einer `.ini` Datei:

1. `config_gmt.ini` im aktuellen Ordner
2. `config.ini` im aktuellen Ordner
3. irgendeine `*.ini` im aktuellen Ordner
4. rekursiv darunter

## Verfuegbare Reports anzeigen

```powershell
python nemo_import_export.py --showreports
```

Ausgabeformat:

```text
021;(DEFICIENCIES) Customers TOP 25;deficiencies_customers_top_25
```

Spalten: Nummer, Display Name, Internal Name.

## Gesamtindex neu erzeugen

Der Index zeigt, welche Reports verfuegbar sind:

```powershell
python nemo_import_export.py --refresh-index
```

Ergebnis:

```text
exports/master_data_reports/reports_index.csv
exports/master_data_reports/reports_metadata.json
exports/master_data_reports/sql/*.sql
```

Bei Einzel- oder Auswahl-Exports bleibt dieser Index erhalten. Er wird nur ohne Auswahl oder mit `--refresh-index` neu geschrieben.

## Einzelnen Report auslesen

Beispiel: Reportdaten als CSV in den Ordner `reports` schreiben:

```powershell
python nemo_import_export.py -r "(DEFICIENCIES) Customers TOP 25" --data-output ".\reports" --no-sql
```

Der Report kann per `displayName`, `internalName` oder `id` angegeben werden:

```powershell
python nemo_import_export.py -r "deficiencies_customers_top_25" --data-output ".\reports" --no-sql
```

## Mehrere Reports auslesen

```powershell
python nemo_import_export.py -r "(DEFICIENCIES) Customers TOP 25" -r "(DEFICIENCIES) Suppliers TOP 25" --data-output ".\reports" --no-sql
```

## Reports per Suchtext auslesen

Alle Reports, deren Display Name oder Internal Name den Text enthaelt:

```powershell
python nemo_import_export.py --contains "TOP 25" --data-output ".\reports" --no-sql
```

## Reports aus Datei auslesen

Datei `report_liste.txt`:

```text
(DEFICIENCIES) Customers TOP 25
deficiencies_suppliers_top_25
```

Aufruf:

```powershell
python nemo_import_export.py --report-file ".\report_liste.txt" --data-output ".\reports" --no-sql
```

## Alle Reportdaten exportieren

Achtung: Das kann laenger dauern.

```powershell
python nemo_import_export.py --export-data
```

Standardausgabe:

```text
exports/master_data_reports/data/*.csv
```

Mit eigenem Zielordner:

```powershell
python nemo_import_export.py --export-data --data-output ".\reports"
```

## Wichtige Parameter

| Parameter | Bedeutung |
| --- | --- |
| `-c`, `--config` | Pfad zur `.ini` Datei. Optional, wenn eine `.ini` im Projekt liegt. |
| `--showreports` | Zeigt die verfuegbaren Reports an und beendet das Skript. |
| `--refresh-index` | Erzeugt den Gesamtindex neu. |
| `-r`, `--report` | Waehlt einen konkreten Report aus. Mehrfach verwendbar. |
| `--contains` | Waehlt Reports per Teiltext aus. |
| `--report-file` | Liest Reportnamen aus einer Textdatei. |
| `--data-output` | Zielordner fuer CSV-Daten. Aktiviert automatisch den Datenexport. |
| `--no-sql` | Schreibt keine SQL-Dateien. Praktisch beim reinen CSV-Export. |
| `-p`, `--project` | NEMO Projektname. Standard: `Master Data`. |

