#!/usr/bin/env python3
"""Read-only check of the exact integration point in the active GUI-v1 Main.qml."""
import re
import sys
from pathlib import Path

# Only accept the known static model, either original or already patched.
MODEL = re.compile(
    r'\bListModel\s*\{\s*id\s*:\s*overviewModel\s*'
    r'ListElement\s*\{\s*pageSource\s*:\s*"OverviewHub\.qml"\s*\}\s*'
    r'ListElement\s*\{\s*pageSource\s*:\s*"OverviewTiles\.qml"\s*\}\s*'
    r'(?:ListElement\s*\{\s*pageSource\s*:\s*"OverviewCustom\.qml"\s*\}\s*)?'
    r'\}\s*Component\s*\{\s*id\s*:\s*overviewComponent\b'
)

def compatible(text):
    return (len(MODEL.findall(text)) == 1
            and len(re.findall(r'\bid\s*:\s*overviewModel\b', text)) == 1
            and text.count('"OverviewCustom.qml"') <= 1)

if __name__ == "__main__":
    try:
        if len(sys.argv) != 2 or not compatible(Path(sys.argv[1]).read_text()):
            raise ValueError("Main.qml: erwartetes overviewModel nicht eindeutig gefunden")
    except (OSError, ValueError) as exc:
        print(f"CustomOverview: {exc}", file=sys.stderr)
        sys.exit(1)
