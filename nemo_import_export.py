"""
Export NEMO report definitions from a project.

Default behavior:
  - reads all reports from the NEMO project "Master Data"
  - writes one SQL file per report
  - writes a JSON metadata dump
  - writes a CSV index

Optional:
  - with --export-data, executes every report and writes the result as CSV
  - with --report/--contains, limits the export to selected reports
  - with --refresh-index, regenerates the full report catalog on demand
  - with --showreports, prints the available reports and exits
"""

import argparse
import csv
import json
import logging
import re
import sys
import unicodedata
from dataclasses import asdict, is_dataclass
from pathlib import Path
from typing import Any, Dict, Iterable, List, Optional, Tuple

from nemo_library import NemoLibrary


DEFAULT_PROJECT = "Master Data"
DEFAULT_OUTPUT_DIR = Path("exports") / "master_data_reports"
DEFAULT_CONFIG_CANDIDATES = ("config_gmt.ini", "config.ini")

log = logging.getLogger("nemo_import_export")


def find_default_config(search_root: Path = Path(".")) -> Optional[Path]:
    search_root = search_root.resolve()

    for candidate in DEFAULT_CONFIG_CANDIDATES:
        path = search_root / candidate
        if path.exists():
            return path

    root_ini_files = sorted(search_root.glob("*.ini"), key=lambda path: path.name.casefold())
    if root_ini_files:
        return root_ini_files[0]

    recursive_ini_files = sorted(
        (path for path in search_root.rglob("*.ini") if path.parent != search_root),
        key=lambda path: str(path).casefold(),
    )
    if recursive_ini_files:
        return recursive_ini_files[0]

    return None


def resolve_config_path(config_arg: Optional[str]) -> Optional[Path]:
    if config_arg:
        return Path(config_arg)
    return find_default_config()


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Liest alle NEMO Reports aus einem Projekt und exportiert sie lokal.",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
Beispiele:
  python nemo_import_export.py
  python nemo_import_export.py -c config_gmt.ini
  python nemo_import_export.py -p "Master Data" -o ./exports/master_data
  python nemo_import_export.py --export-data
  python nemo_import_export.py -r "(DEFICIENCIES) Addresses" --data-output ./exports/selected
  python nemo_import_export.py --contains paDQM --data-output ./exports/padqm
  python nemo_import_export.py --refresh-index
  python nemo_import_export.py --showreports
        """,
    )
    parser.add_argument(
        "-c",
        "--config",
        default=None,
        help="Pfad zur NEMO config.ini Datei. Ohne Angabe wird nach *.ini gesucht.",
    )
    parser.add_argument(
        "-p",
        "--project",
        default=DEFAULT_PROJECT,
        help='NEMO Projektname. Default: "Master Data".',
    )
    parser.add_argument(
        "-o",
        "--output",
        default=str(DEFAULT_OUTPUT_DIR),
        help=f"Ausgabeverzeichnis. Default: {DEFAULT_OUTPUT_DIR}",
    )
    parser.add_argument(
        "--filter",
        default="*",
        help='Optionaler Report-Filter fuer nemo_library.getReports(). Default: "*".',
    )
    parser.add_argument(
        "-r",
        "--report",
        action="append",
        default=[],
        help="Ausgewaehlter Report per displayName, internalName oder id. Kann mehrfach verwendet werden.",
    )
    parser.add_argument(
        "--contains",
        action="append",
        default=[],
        help="Waehlt Reports, deren displayName oder internalName diesen Text enthaelt. Kann mehrfach verwendet werden.",
    )
    parser.add_argument(
        "--report-file",
        default=None,
        help="Textdatei mit auszuwaehlenden Reports, ein displayName/internalName/id pro Zeile.",
    )
    parser.add_argument(
        "--refresh-index",
        action="store_true",
        help="Gesamtindex und Metadata-Datei neu erzeugen, auch bei einer Report-Auswahl.",
    )
    parser.add_argument(
        "--showreports",
        "--show-reports",
        action="store_true",
        help="Verfuegbare Reports als Liste ausgeben und beenden.",
    )
    parser.add_argument(
        "--no-sql",
        action="store_true",
        help="Keine einzelnen SQL-Dateien schreiben.",
    )
    parser.add_argument(
        "--export-data",
        action="store_true",
        help="Reports zusaetzlich ausfuehren und die Ergebnisse als CSV exportieren.",
    )
    parser.add_argument(
        "--data-output",
        default=None,
        help="Zielordner fuer die CSV-Ausgabe ausgefuehrter Reports. Aktiviert automatisch --export-data.",
    )
    parser.add_argument(
        "--separator",
        default=";",
        help='CSV-Trennzeichen fuer --export-data und den Index. Default: ";".',
    )
    parser.add_argument(
        "--encoding",
        default="utf-8-sig",
        help='Datei-Encoding fuer CSV/SQL-Ausgaben. Default: "utf-8-sig".',
    )
    parser.add_argument(
        "--max-reports",
        type=int,
        default=None,
        help="Optional nur die ersten N Reports verarbeiten, hilfreich zum Testen.",
    )
    parser.add_argument(
        "-v",
        "--verbose",
        action="store_true",
        help="Mehr Log-Ausgaben anzeigen.",
    )
    return parser.parse_args()


def setup_logging(verbose: bool) -> None:
    logging.basicConfig(
        level=logging.DEBUG if verbose else logging.INFO,
        format="%(asctime)s [%(levelname)s] %(message)s",
        datefmt="%H:%M:%S",
    )


def report_to_dict(report: Any) -> Dict[str, Any]:
    if isinstance(report, dict):
        return dict(report)
    if hasattr(report, "to_dict") and callable(report.to_dict):
        return report.to_dict()
    if is_dataclass(report):
        return asdict(report)

    keys = (
        "id",
        "projectId",
        "tenant",
        "displayName",
        "internalName",
        "description",
        "querySyntax",
        "columns",
        "reportCategories",
        "displayNameTranslations",
        "descriptionTranslations",
    )
    return {key: getattr(report, key) for key in keys if hasattr(report, key)}


def read_report_file(path: Path) -> List[str]:
    values: List[str] = []
    for line in path.read_text(encoding="utf-8-sig").splitlines():
        value = line.strip()
        if value and not value.startswith("#"):
            values.append(value)
    return values


def report_identifiers(report: Dict[str, Any]) -> List[str]:
    return [
        str(value).casefold()
        for value in (
            report.get("displayName"),
            report.get("internalName"),
            report.get("id"),
        )
        if value
    ]


def select_reports(
    reports: List[Dict[str, Any]],
    exact_values: List[str],
    contains_values: List[str],
) -> List[Dict[str, Any]]:
    exact = {value.strip().casefold() for value in exact_values if value.strip()}
    contains = [value.strip().casefold() for value in contains_values if value.strip()]
    if not exact and not contains:
        return reports

    selected: List[Dict[str, Any]] = []
    for report in reports:
        identifiers = report_identifiers(report)
        is_exact_match = bool(exact.intersection(identifiers))
        is_contains_match = any(
            needle in identifier
            for needle in contains
            for identifier in identifiers[:2]
        )
        if is_exact_match or is_contains_match:
            selected.append(report)
    return selected


def normalize_filename(value: Optional[str], fallback: str) -> str:
    text = (value or fallback).strip()
    text = unicodedata.normalize("NFKD", text)
    text = "".join(ch for ch in text if not unicodedata.combining(ch))
    text = text.encode("ascii", "ignore").decode("ascii")
    text = re.sub(r'[<>:"/\\|?*\x00-\x1f]+', "_", text)
    text = re.sub(r"\s+", " ", text).strip(" ._")
    return (text or fallback)[:120]


def unique_report_paths(
    reports: Iterable[Dict[str, Any]],
    base_dir: Path,
    suffix: str,
) -> List[Path]:
    seen: Dict[str, int] = {}
    paths: List[Path] = []

    for index, report in enumerate(reports, start=1):
        preferred_name = report.get("displayName") or report.get("internalName")
        base_name = normalize_filename(preferred_name, f"report_{index:03d}")
        name_key = base_name.casefold()
        seen[name_key] = seen.get(name_key, 0) + 1

        if seen[name_key] > 1:
            filename = f"{index:03d}_{base_name}_{seen[name_key]}{suffix}"
        else:
            filename = f"{index:03d}_{base_name}{suffix}"
        paths.append(base_dir / filename)

    return paths


def write_json(path: Path, data: Any) -> None:
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")


def write_report_sql_files(
    reports: List[Dict[str, Any]],
    sql_dir: Path,
    encoding: str,
) -> Dict[int, str]:
    sql_dir.mkdir(parents=True, exist_ok=True)
    sql_paths = unique_report_paths(reports, sql_dir, ".sql")
    written: Dict[int, str] = {}

    for index, (report, sql_path) in enumerate(zip(reports, sql_paths)):
        query = report.get("querySyntax") or ""
        if not query.strip():
            continue
        sql_path.write_text(query.rstrip() + "\n", encoding=encoding)
        written[index] = str(sql_path)

    return written


def load_report_dataframe(nemo: NemoLibrary, project: str, report: Dict[str, Any]) -> Any:
    report_id = report.get("id")
    if report_id:
        return nemo.LoadReport(projectname=project, report_guid=report_id)

    display_name = report.get("displayName")
    if display_name:
        return nemo.LoadReport(projectname=project, report_name=display_name)

    internal_name = report.get("internalName")
    raise ValueError(f"Report ohne id/displayName kann nicht geladen werden: {internal_name}")


def export_report_data(
    nemo: NemoLibrary,
    project: str,
    reports: List[Dict[str, Any]],
    data_dir: Path,
    separator: str,
    encoding: str,
) -> Tuple[Dict[int, str], Dict[int, Tuple[int, int]], Dict[int, str]]:
    data_dir.mkdir(parents=True, exist_ok=True)
    csv_paths = unique_report_paths(reports, data_dir, ".csv")
    exported: Dict[int, str] = {}
    shapes: Dict[int, Tuple[int, int]] = {}
    errors: Dict[int, str] = {}

    for index, (report, csv_path) in enumerate(zip(reports, csv_paths)):
        name = report.get("displayName") or report.get("internalName") or f"Report {index + 1}"
        try:
            log.info("Lade Reportdaten: %s", name)
            df = load_report_dataframe(nemo, project, report)
            df.to_csv(
                csv_path,
                sep=separator,
                encoding=encoding,
                index=False,
                quoting=csv.QUOTE_ALL,
            )
            exported[index] = str(csv_path)
            shapes[index] = (len(df), len(df.columns))
            log.info("OK: %s -> %s Zeilen, %s Spalten", name, len(df), len(df.columns))
        except Exception as exc:
            errors[index] = f"{type(exc).__name__}: {exc}"
            log.error("Fehler beim Datenexport fuer %s: %s", name, exc)

    return exported, shapes, errors


def write_index_csv(
    path: Path,
    reports: List[Dict[str, Any]],
    sql_files: Dict[int, str],
    data_files: Dict[int, str],
    data_shapes: Dict[int, Tuple[int, int]],
    data_errors: Dict[int, str],
    separator: str,
    encoding: str,
) -> None:
    fieldnames = [
        "nr",
        "displayName",
        "internalName",
        "id",
        "description",
        "reportCategories",
        "columns",
        "hasQuerySyntax",
        "sqlFile",
        "dataFile",
        "rows",
        "columnsCount",
        "dataExportError",
    ]

    with path.open("w", encoding=encoding, newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=fieldnames, delimiter=separator)
        writer.writeheader()
        for index, report in enumerate(reports):
            rows, columns_count = data_shapes.get(index, ("", ""))
            writer.writerow(
                {
                    "nr": index + 1,
                    "displayName": report.get("displayName") or "",
                    "internalName": report.get("internalName") or "",
                    "id": report.get("id") or "",
                    "description": report.get("description") or "",
                    "reportCategories": "|".join(report.get("reportCategories") or []),
                    "columns": "|".join(report.get("columns") or []),
                    "hasQuerySyntax": bool((report.get("querySyntax") or "").strip()),
                    "sqlFile": sql_files.get(index, ""),
                    "dataFile": data_files.get(index, ""),
                    "rows": rows,
                    "columnsCount": columns_count,
                    "dataExportError": data_errors.get(index, ""),
                }
            )


def main() -> int:
    args = parse_args()
    setup_logging(args.verbose)

    if args.data_output:
        args.export_data = True

    config_path = resolve_config_path(args.config)
    if not config_path:
        log.error("Keine *.ini Config-Datei im Hauptordner oder darunter gefunden.")
        return 2
    if not config_path.exists():
        log.error("Config-Datei nicht gefunden: %s", config_path)
        return 2
    if not args.config:
        log.info("Automatisch gefundene Config: %s", config_path)

    output_dir = Path(args.output)
    output_dir.mkdir(parents=True, exist_ok=True)

    log.info("Verbinde mit NEMO ueber Config: %s", config_path)
    nemo = NemoLibrary(config_file=str(config_path))

    log.info("Lese Reports aus Projekt '%s'...", args.project)
    reports_raw = nemo.getReports(projectname=args.project, filter=args.filter)
    all_reports = [report_to_dict(report) for report in reports_raw]
    all_reports.sort(key=lambda item: (item.get("displayName") or item.get("internalName") or "").casefold())

    if not all_reports:
        log.warning("Keine Reports gefunden.")
        return 0

    if args.showreports:
        for index, report in enumerate(all_reports, start=1):
            display_name = report.get("displayName") or ""
            internal_name = report.get("internalName") or ""
            print(f"{index:03d};{display_name};{internal_name}")
        return 0

    report_selection = list(args.report)
    selection_requested = bool(report_selection or args.contains or args.report_file)
    if args.report_file:
        report_file = Path(args.report_file)
        if not report_file.exists():
            log.error("Report-Auswahldatei nicht gefunden: %s", report_file)
            return 2
        report_selection.extend(read_report_file(report_file))

    reports = select_reports(
        reports=all_reports,
        exact_values=report_selection,
        contains_values=args.contains,
    )

    if args.max_reports is not None:
        reports = reports[: args.max_reports]

    if not reports:
        log.warning("Keine passenden Reports gefunden.")
        return 0

    log.info("%d Reports gefunden.", len(reports))

    metadata_path = output_dir / "reports_metadata.json"
    index_path = output_dir / "reports_index.csv"
    should_write_catalog = args.refresh_index or not selection_requested
    catalog_reports = all_reports if args.refresh_index and selection_requested else reports

    sql_files: Dict[int, str] = {}
    if not args.no_sql:
        sql_reports = catalog_reports if should_write_catalog else reports
        sql_files = write_report_sql_files(
            reports=sql_reports,
            sql_dir=output_dir / "sql",
            encoding=args.encoding,
        )
        log.info("%d SQL-Dateien geschrieben.", len(sql_files))

    data_files: Dict[int, str] = {}
    data_shapes: Dict[int, Tuple[int, int]] = {}
    data_errors: Dict[int, str] = {}
    if args.export_data:
        data_dir = Path(args.data_output) if args.data_output else output_dir / "data"
        data_files, data_shapes, data_errors = export_report_data(
            nemo=nemo,
            project=args.project,
            reports=reports,
            data_dir=data_dir,
            separator=args.separator,
            encoding=args.encoding,
        )

    if should_write_catalog:
        catalog_matches_export_selection = catalog_reports is reports
        write_json(metadata_path, catalog_reports)
        write_index_csv(
            path=index_path,
            reports=catalog_reports,
            sql_files=sql_files,
            data_files=data_files if catalog_matches_export_selection else {},
            data_shapes=data_shapes if catalog_matches_export_selection else {},
            data_errors=data_errors if catalog_matches_export_selection else {},
            separator=args.separator,
            encoding=args.encoding,
        )
    else:
        log.info("Index bleibt unveraendert: %s", index_path)

    log.info("Fertig.")
    if should_write_catalog:
        log.info("Metadata: %s", metadata_path)
        log.info("Index:    %s", index_path)
    if sql_files:
        log.info("SQL:      %s", output_dir / "sql")
    if args.export_data:
        log.info("Daten:    %s", Path(args.data_output) if args.data_output else output_dir / "data")
        if data_errors:
            log.warning("%d Reportdaten-Exports sind fehlgeschlagen. Details stehen im Index.", len(data_errors))

    return 1 if data_errors else 0


if __name__ == "__main__":
    sys.exit(main())
