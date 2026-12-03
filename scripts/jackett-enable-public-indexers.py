#!/usr/bin/env python3
"""Enable Jackett public indexers using their default setup configuration."""

from __future__ import annotations

import json
import os
import time
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import quote, urlencode
from urllib.request import Request, urlopen

API_ROOT = os.environ.get("JACKETT_URL", "http://127.0.0.1:9117").rstrip("/") + "/api/v2.0"
SERVER_CONFIG = Path(os.environ.get("JACKETT_DATA_DIR", "/var/lib/jackett")) / "ServerConfig.json"
API_KEY = ""


def authenticated_url(path: str) -> str:
    if not API_KEY:
        raise RuntimeError("Jackett API key has not been loaded.")
    url = API_ROOT + path
    return url + ("&" if "?" in url else "?") + urlencode({"apikey": API_KEY})


def api(path: str = "", method: str = "GET", payload=None, timeout: int = 15):
    data = None if payload is None else json.dumps(payload).encode("utf-8")
    request = Request(
        authenticated_url(path),
        data=data,
        method=method,
        headers={"Accept": "application/json", "Content-Type": "application/json"},
    )
    with urlopen(request, timeout=timeout) as response:
        body = response.read()
        if not body:
            return None
        return json.loads(body.decode("utf-8"))


def wait_for_jackett(timeout: int = 180) -> None:
    global API_KEY
    deadline = time.monotonic() + timeout
    last_error: Exception | None = None
    while time.monotonic() < deadline:
        try:
            server_config = json.loads(SERVER_CONFIG.read_text(encoding="utf-8"))
            api_key = server_config.get("APIKey", "")
            if not isinstance(api_key, str) or not api_key:
                raise RuntimeError("Jackett ServerConfig.json has no APIKey.")
            API_KEY = api_key
            api("/indexers", timeout=5)
            return
        except (OSError, json.JSONDecodeError, HTTPError, URLError, TimeoutError, RuntimeError) as error:
            last_error = error
            time.sleep(2)
    raise RuntimeError(f"Jackett did not become ready: {last_error}")


def main() -> None:
    wait_for_jackett()
    indexers = api("/indexers")
    if not isinstance(indexers, list):
        raise RuntimeError("Jackett returned an unexpected indexer list.")

    targets = [
        item for item in indexers
        if str(item.get("type", "")).lower() == "public"
        and not item.get("configured", False)
    ]
    print(f"Jackett: {len(targets)} unconfigured public indexers found.")

    enabled = 0
    failed = 0
    for item in targets:
        indexer_id = str(item.get("id", ""))
        name = str(item.get("name", indexer_id))
        if not indexer_id:
            continue
        encoded_id = quote(indexer_id, safe="")
        try:
            # Jackett's API requires its API key on every /api/v2.0 request.
            config = api(f"/indexers/{encoded_id}/config")
            if not isinstance(config, list):
                raise RuntimeError("unexpected indexer configuration response")
            api(f"/indexers/{encoded_id}/config", method="POST", payload=config)
            enabled += 1
            print(f"[enabled] {name}")
        except (HTTPError, URLError, TimeoutError, ValueError, RuntimeError) as error:
            failed += 1
            print(f"[skipped] {name}: {error}")
        except Exception as error:  # Keep processing the rest of the catalog.
            failed += 1
            print(f"[skipped] {name}: {type(error).__name__}: {error}")
        time.sleep(0.1)

    print(f"Jackett public indexers: enabled={enabled}, skipped/failed={failed}.")


if __name__ == "__main__":
    main()
