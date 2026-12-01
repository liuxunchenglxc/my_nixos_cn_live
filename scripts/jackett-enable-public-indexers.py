#!/usr/bin/env python3
"""Enable Jackett's public indexers using their default setup configuration."""

from __future__ import annotations

import json
import os
import time
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen

BASE_URL = os.environ.get("JACKETT_URL", "http://127.0.0.1:9117").rstrip("/") + "/api/v2.0/indexers"


def api(path: str = "", method: str = "GET", payload=None, timeout: int = 15):
    data = None if payload is None else json.dumps(payload).encode("utf-8")
    request = Request(
        BASE_URL + path,
        data=data,
        method=method,
        headers={"Accept": "application/json", "Content-Type": "application/json"},
    )
    with urlopen(request, timeout=timeout) as response:
        body = response.read()
        if not body:
            return None
        return json.loads(body.decode("utf-8"))


def main() -> None:
    indexers = api()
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
            # This mirrors Jackett's Add Indexer workflow: GET the default
            # setup form, then POST those defaults back to the same endpoint.
            config = api(f"/{encoded_id}/config")
            if not isinstance(config, list):
                raise RuntimeError("unexpected indexer configuration response")
            api(f"/{encoded_id}/config", method="POST", payload=config)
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
