#!/usr/bin/env python3
"""Create a factual inventory of installed Debian packages and copyright files.

This reports package metadata and copyright-file coverage; it does not determine
whether every bundled work or asset is correctly licensed.
"""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import sys


def parse_status(path):
    text = path.read_text(encoding="utf-8", errors="replace")
    records = []
    for paragraph in text.split("\\n\\n"):
        fields = {}
        current = None
        for line in paragraph.splitlines():
            if line.startswith((" ", "\\t")) and current:
                fields[current] += "\\n" + line
            elif ": " in line:
                key, value = line.split(": ", 1)
                fields[key] = value
                current = key
        if fields.get("Status") == "install ok installed" and fields.get("Package"):
            records.append(fields)
    return records


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path, help="root of extracted live filesystem")
    parser.add_argument("--output-dir", type=Path, required=True)
    args = parser.parse_args()
    root = args.root.resolve()
    status = root / "var/lib/dpkg/status"
    if not status.is_file():
        parser.error(f"dpkg status database not found: {status}")
    packages = parse_status(status)
    if not packages:
        parser.error("no installed packages found in dpkg status database")

    rows = []
    for item in sorted(packages, key=lambda x: x["Package"]):
        name = item["Package"]
        doc_name = name.split(":", 1)[0]
        copyright_path = root / "usr/share/doc" / doc_name / "copyright"
        exists = os.path.lexists(copyright_path)
        is_symlink = copyright_path.is_symlink()
        digest = ""
        if exists and copyright_path.is_file() and not is_symlink:
            h = hashlib.sha256()
            with copyright_path.open("rb") as stream:
                for chunk in iter(lambda: stream.read(1024 * 1024), b""):
                    h.update(chunk)
            digest = h.hexdigest()
        rows.append({
            "package": name,
            "version": item.get("Version", ""),
            "architecture": item.get("Architecture", ""),
            "source": item.get("Source", ""),
            "copyright_file": f"/usr/share/doc/{doc_name}/copyright" if exists else "",
            "copyright_present": exists,
            "copyright_is_symlink": is_symlink,
            "copyright_sha256": digest,
        })

    args.output_dir.mkdir(parents=True, exist_ok=True)
    json_path = args.output_dir / "package-license-inventory.json"
    csv_path = args.output_dir / "package-license-inventory.csv"
    summary_path = args.output_dir / "package-license-inventory-summary.txt"
    payload = {
        "schema_version": 1,
        "scope": "packages with Status: install ok installed in the image dpkg database",
        "package_count": len(rows),
        "copyright_file_present_count": sum(r["copyright_present"] for r in rows),
        "copyright_file_missing_count": sum(not r["copyright_present"] for r in rows),
        "packages": rows,
        "limitations": [
            "Presence of a Debian copyright file is not a legal compliance determination.",
            "Copyright files may summarize upstream licensing and may not enumerate every bundled asset.",
            "Packages without a package-specific file may share documentation or use another layout.",
            "The report covers installed packages in this filesystem only, not build-host tools or downloaded source archives.",
            "Human review of license texts, firmware, fonts, themes, icons, trademarks and distribution obligations remains required.",
        ],
    }
    json_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False) + "\\n", encoding="utf-8")
    with csv_path.open("w", newline="", encoding="utf-8") as stream:
        writer = csv.DictWriter(stream, fieldnames=list(rows[0]))
        writer.writeheader()
        writer.writerows(rows)
    summary_path.write_text(
        "BLACKSTAR LINUX — package/copyright inventory\\n"
        f"Installed packages: {len(rows)}\\n"
        f"Packages with copyright file: {payload['copyright_file_present_count']}\\n"
        f"Packages without package-specific copyright file: {payload['copyright_file_missing_count']}\\n"
        "This is a coverage report, not a license-compliance approval.\\n",
        encoding="utf-8",
    )
    print(summary_path.read_text(encoding="utf-8"), end="")
    print(f"JSON: {json_path}")
    print(f"CSV: {csv_path}")


if __name__ == "__main__":
    main()
