import sys
import json
import ijson
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent
RAW_DATA_DIR = PROJECT_ROOT / "extraction" / "raw_data"


def convert(condition: str):
    filepath = RAW_DATA_DIR / f"{condition}.json"
    ndjson_path = RAW_DATA_DIR / f"{condition}_ndjson.json"

    if not filepath.exists():
        print(f"[ERROR] {filepath} not found")
        sys.exit(1)

    count = 0
    with open(filepath, "rb") as f_in, open(ndjson_path, "w", encoding="utf-8") as f_out:
        for record in ijson.items(f_in, "item", use_float=True):
            wrapped = {"raw_json": json.dumps(record, ensure_ascii=False)}
            f_out.write(json.dumps(wrapped, ensure_ascii=False) + "\n")
            count += 1
            if count % 5000 == 0:
                print(f"    ...converted {count} records so far")

    print(f"[DONE] {condition}: {count} records converted -> {ndjson_path.name}")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Usage: python convert_to_ndjson.py <condition>")
        sys.exit(1)
    convert(sys.argv[1])