# API configuration
BASE_URL = "https://clinicaltrials.gov/api/v2/studies"
PAGE_SIZE = 100  # studies per page (API max is generally 1000, but smaller pages = safer/faster iteration)

# Scope: therapeutic areas for this project
CONDITIONS = [
    "diabetes",
    "oncology",
    "cardiovascular disease",
    "alzheimer",
    "autoimmune"
]

# Retry settings
MAX_RETRIES = 5
BACKOFF_BASE_SECONDS = 2  # exponential: 2, 4, 8, 16, 32 seconds

# Output
RAW_DATA_DIR = "extraction/raw_data"
LOG_DIR = "extraction/logs"