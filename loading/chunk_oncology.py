from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent

SOURCE = PROJECT_ROOT / "extraction" / "raw_data" / "oncology_ndjson.json"
OUT_DIR = PROJECT_ROOT / "extraction" / "raw_data"
CHUNK_SIZE = 10000

def main():
    chunk_num = 0
    lines = []
    with open(SOURCE, "r", encoding="utf-8") as f:
        for line in f:
            lines.append(line)
            if len(lines) == CHUNK_SIZE:
                out_path = OUT_DIR / f"oncology_chunk_{chunk_num}.json"
                with open(out_path, "w", encoding="utf-8") as out:
                    out.writelines(lines)
                print(f"wrote chunk {chunk_num} ({len(lines)} lines)")
                lines = []
                chunk_num += 1
    if lines:
        out_path = OUT_DIR / f"oncology_chunk_{chunk_num}.json"
        with open(out_path, "w", encoding="utf-8") as out:
            out.writelines(lines)
        print(f"wrote chunk {chunk_num} ({len(lines)} lines)")

if __name__ == "__main__":
    main()