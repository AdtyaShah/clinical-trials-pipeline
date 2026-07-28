import json
import os
import sys
from datetime import datetime

# allow running this script directly from project root
sys.path.append(os.path.dirname(os.path.abspath(__file__)))

from utils.logger import setup_logger
from utils.api_client import fetch_with_retry, APIClientError
import config


def extract_condition(condition: str, logger) -> list:
    """
    Pull all studies for a given condition, handling pagination.
    Returns a list of raw study records (dicts).
    """
    all_studies = []
    next_page_token = None
    page_num = 1

    logger.info(f"--- Starting extraction for condition: '{condition}' ---")

    while True:
        params = {
            "query.cond": condition,
            "pageSize": config.PAGE_SIZE,
            "format": "json",
        }
        if next_page_token:
            params["pageToken"] = next_page_token

        try:
            data = fetch_with_retry(
                url=config.BASE_URL,
                params=params,
                max_retries=config.MAX_RETRIES,
                backoff_base=config.BACKOFF_BASE_SECONDS,
            )
        except APIClientError as e:
            logger.error(
                f"Giving up on '{condition}' at page {page_num} after retries: {e}"
            )
            break

        studies = data.get("studies", [])

        # Edge case: page returned zero studies but claims a next token - stop to avoid infinite loop
        if not studies and not data.get("nextPageToken"):
            logger.info(f"No more studies for '{condition}'. Stopping.")
            break

        all_studies.extend(studies)
        logger.info(
            f"'{condition}' — page {page_num}: pulled {len(studies)} studies "
            f"(running total: {len(all_studies)})"
        )

        next_page_token = data.get("nextPageToken")
        if not next_page_token:
            logger.info(f"Reached last page for '{condition}'.")
            break

        page_num += 1

    return all_studies


def deduplicate_by_nct_id(studies: list, logger) -> list:
    """
    Edge case: pagination can occasionally shift if new studies are
    registered mid-pull, causing duplicate NCT IDs across pages.
    """
    seen = {}
    duplicates = 0

    for study in studies:
        try:
            nct_id = study["protocolSection"]["identificationModule"]["nctId"]
        except KeyError:
            logger.warning("Study missing nctId - skipping in dedup, keeping as-is.")
            continue

        if nct_id in seen:
            duplicates += 1
        else:
            seen[nct_id] = study

    if duplicates:
        logger.warning(f"Removed {duplicates} duplicate studies by NCT ID.")

    return list(seen.values())


def main():
    logger = setup_logger(config.LOG_DIR)
    logger.info("=== EXTRACTION RUN STARTED ===")
    start_time = datetime.now()

    os.makedirs(config.RAW_DATA_DIR, exist_ok=True)

    total_saved = 0

    for condition in config.CONDITIONS:
        studies = extract_condition(condition, logger)

        if not studies:
            logger.warning(f"No studies retrieved for '{condition}'. Skipping save.")
            continue

        deduped = deduplicate_by_nct_id(studies, logger)

        safe_name = condition.replace(" ", "_")
        out_path = os.path.join(config.RAW_DATA_DIR, f"{safe_name}.json")

        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(deduped, f, ensure_ascii=False)

        logger.info(f"Saved {len(deduped)} studies for '{condition}' -> {out_path}")
        total_saved += len(deduped)

    elapsed = (datetime.now() - start_time).total_seconds()
    logger.info(
        f"=== EXTRACTION RUN COMPLETE — {total_saved} total studies saved "
        f"in {elapsed:.1f}s ==="
    )


if __name__ == "__main__":
    main()