import os
import json
import ijson
from pathlib import Path
from google.cloud import bigquery
from google.oauth2 import service_account
from dotenv import load_dotenv

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent

load_dotenv(PROJECT_ROOT / ".env")

PROJECT_ID = os.getenv("GCP_PROJECT_ID")
DATASET = os.getenv("BQ_DATASET")
CREDENTIALS_PATH = PROJECT_ROOT / "service-account-key.json"

RAW_DATA_DIR = PROJECT_ROOT / "extraction" / "raw_data"
CONDITIONS = ["diabetes", "oncology", "cardiovascular", "alzheimer", "autoimmune"]


def get_client():
    credentials = service_account.Credentials.from_service_account_file(str(CREDENTIALS_PATH))
    return bigquery.Client(project=PROJECT_ID, credentials=credentials)


def convert_to_ndjson_streaming(filepath: Path, ndjson_path: Path) -> int:
    """
    Streams the raw JSON array file record-by-record using ijson,
    instead of json.load()'ing the whole file into memory.
    Writes one NDJSON line per record, wrapped as {"raw_json": "<record as string>"}.
    Returns the record count.
    """
    count = 0
    with open(filepath, "rb") as f_in, open(ndjson_path, "w", encoding="utf-8") as f_out:
        # 'item' means: iterate over each element of the top-level array
        for record in ijson.items(f_in, "item", use_float=True):
            wrapped = {"raw_json": json.dumps(record, ensure_ascii=False)}
            f_out.write(json.dumps(wrapped, ensure_ascii=False) + "\n")
            count += 1
            if count % 5000 == 0:
                print(f"    ...converted {count} records so far")
    return count


def load_condition_to_bq(client, condition: str):
    filepath = RAW_DATA_DIR / f"{condition}.json"
    if not filepath.exists():
        print(f"[SKIP] {filepath} not found")
        return

    table_id = f"{PROJECT_ID}.{DATASET}.raw_studies_{condition}"
    ndjson_path = RAW_DATA_DIR / f"{condition}_ndjson.json"

    print(f"[CONVERT] {condition}: streaming raw JSON -> NDJSON...")
    record_count = convert_to_ndjson_streaming(filepath, ndjson_path)
    print(f"[CONVERT DONE] {condition}: {record_count} records converted")

    job_config = bigquery.LoadJobConfig(
        source_format=bigquery.SourceFormat.NEWLINE_DELIMITED_JSON,
        schema=[bigquery.SchemaField("raw_json", "JSON")],
        write_disposition="WRITE_TRUNCATE",
    )

    print(f"[LOAD] {condition}: uploading to {table_id}")

    with open(ndjson_path, "rb") as source_file:
        load_job = client.load_table_from_file(source_file, table_id, job_config=job_config)

    load_job.result()
    table = client.get_table(table_id)
    print(f"[DONE] {condition}: loaded {table.num_rows} rows into {table_id}")


def main():
    client = get_client()
    for condition in CONDITIONS:
        load_condition_to_bq(client, condition)


if __name__ == "__main__":
    main()