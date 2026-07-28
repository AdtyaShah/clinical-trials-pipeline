import os
from dotenv import load_dotenv
from google.cloud import bigquery

load_dotenv()

project_id = os.getenv("GCP_PROJECT_ID")
dataset_id = os.getenv("BQ_DATASET")

print(f"Connecting to project: {project_id}")
print(f"Target dataset: {dataset_id}")

client = bigquery.Client(project=project_id)

dataset_ref = client.dataset(dataset_id)
dataset = client.get_dataset(dataset_ref)

print(f"✅ Successfully connected. Dataset location: {dataset.location}")