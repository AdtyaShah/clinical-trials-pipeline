import time
import requests
import logging

logger = logging.getLogger("extraction")


class APIClientError(Exception):
    """Raised when the API request fails after all retries."""
    pass


def fetch_with_retry(url: str, params: dict, max_retries: int, backoff_base: int) -> dict:
    """
    Fetch a URL with exponential backoff retry on transient failures
    (rate limits, server errors, timeouts).
    """
    last_exception = None

    for attempt in range(1, max_retries + 1):
        try:
            response = requests.get(url, params=params, timeout=30)

            if response.status_code == 200:
                return response.json()

            if response.status_code == 429:
                wait = backoff_base ** attempt
                logger.warning(
                    f"Rate limited (429). Attempt {attempt}/{max_retries}. "
                    f"Waiting {wait}s before retry."
                )
                time.sleep(wait)
                continue

            if 500 <= response.status_code < 600:
                wait = backoff_base ** attempt
                logger.warning(
                    f"Server error ({response.status_code}). Attempt {attempt}/{max_retries}. "
                    f"Waiting {wait}s before retry."
                )
                time.sleep(wait)
                continue

            # non-retryable client error (e.g. 400 bad request) - fail fast
            response.raise_for_status()

        except requests.exceptions.Timeout as e:
            last_exception = e
            wait = backoff_base ** attempt
            logger.warning(
                f"Request timed out. Attempt {attempt}/{max_retries}. Waiting {wait}s."
            )
            time.sleep(wait)

        except requests.exceptions.RequestException as e:
            last_exception = e
            wait = backoff_base ** attempt
            logger.warning(
                f"Request failed: {e}. Attempt {attempt}/{max_retries}. Waiting {wait}s."
            )
            time.sleep(wait)

    raise APIClientError(
        f"Failed after {max_retries} attempts. Last error: {last_exception}"
    )