#!/usr/bin/env python3
"""Compare thesis pagination and caption positions using Poppler's pdftotext."""

import argparse
import collections
import json
import re
import subprocess
import xml.etree.ElementTree as ET
from pathlib import Path


NS = {"pdf": "http://www.w3.org/1999/xhtml"}
CAPTION = re.compile(r"^(Figure|Table|Algorithm|Listing)\s+(\d+):")
SECTIONS = re.compile(r"^(?:\d+ )?Bibliography$|^Scientific Literature$|^Internet Sources$|^Glossary$")


def inspect(path, pdftotext):
    result = subprocess.run(
        [pdftotext, "-bbox-layout", str(path), "-"],
        check=True, capture_output=True,
    )
    pages = ET.fromstring(result.stdout).findall(".//pdf:page", NS)
    captions, sections, blank_pages, sizes = {}, {}, [], []
    for number, page in enumerate(pages, 1):
        sizes.append([float(page.attrib[axis]) for axis in ("width", "height")])
        if not page.findall(".//pdf:word", NS):
            blank_pages.append(number)
        for line in page.findall(".//pdf:line", NS):
            text = " ".join(word.text or "" for word in line.findall("pdf:word", NS))
            match = CAPTION.match(text)
            if match:
                key = f"{match[1]} {match[2]}"
                if key in captions:
                    raise ValueError(f"Duplicate caption {key} in {path}")
                captions[key] = {
                    "page": number,
                    "x_pt": float(line.attrib["xMin"]),
                    "y_pt": float(line.attrib["yMin"]),
                }
            if SECTIONS.fullmatch(text):
                sections[re.sub(r"^\d+ ", "", text)] = number
    return {
        "pages": len(pages), "sizes_pt": sizes, "blank_pages": blank_pages,
        "sections": sections, "captions": captions,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("reference", type=Path)
    parser.add_argument("updated", type=Path)
    parser.add_argument("--pdftotext", default="pdftotext")
    parser.add_argument("--json", type=Path, help="Write the complete comparison report")
    args = parser.parse_args()
    reference = inspect(args.reference, args.pdftotext)
    updated = inspect(args.updated, args.pdftotext)
    failures = []
    for field in ("pages", "sizes_pt", "blank_pages", "sections"):
        if reference[field] != updated[field]:
            failures.append(f"Different {field}: {reference[field]} vs {updated[field]}")
    old_captions, new_captions = reference["captions"], updated["captions"]
    for key in old_captions.keys() ^ new_captions.keys():
        failures.append(f"Caption missing from one PDF: {key}")
    positions = {}
    for key in old_captions.keys() & new_captions.keys():
        old, new = old_captions[key], new_captions[key]
        if old["page"] != new["page"]:
            failures.append(f"{key} moved from page {old['page']} to {new['page']}")
        positions[key] = {
            "reference": old, "updated": new,
            "dx_pt": round(new["x_pt"] - old["x_pt"], 3),
            "dy_pt": round(new["y_pt"] - old["y_pt"], 3),
        }
    counts = dict(collections.Counter(key.split()[0] for key in old_captions))
    max_y = {
        kind: max(abs(value["dy_pt"]) for key, value in positions.items() if key.startswith(kind + " "))
        for kind in counts if any(key.startswith(kind + " ") for key in positions)
    }
    report = {
        "reference": str(args.reference), "updated": str(args.updated),
        "reference_pages": reference["pages"], "updated_pages": updated["pages"],
        "caption_counts": counts, "max_caption_y_difference_pt": max_y,
        "reference_sections": reference["sections"], "updated_sections": updated["sections"],
        "reference_blank_pages": reference["blank_pages"], "updated_blank_pages": updated["blank_pages"],
        "captions": dict(sorted(positions.items())), "failures": failures,
    }
    if args.json:
        args.json.write_text(json.dumps(report, indent=2) + "\n")
    print(f"Pages: {reference['pages']} -> {updated['pages']}")
    print(f"Numbered captions: {counts}")
    print(f"Maximum vertical caption displacement (pt): {max_y}")
    print("Pagination: " + ("PASS" if not failures else "FAIL"))
    for failure in failures:
        print(f"  {failure}")
    raise SystemExit(bool(failures))


if __name__ == "__main__":
    main()
