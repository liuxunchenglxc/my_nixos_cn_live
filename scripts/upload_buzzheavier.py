#!/usr/bin/env python3
"""Upload a built ISO to BuzzHeavier and publish its link in GitHub Actions."""

from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
import sys
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.parse import quote
from urllib.request import Request, urlopen


def lookup_file_id(token: str, directory_id: str, file_name: str) -> str:
    """Resolve the uploaded file ID from the target directory."""
    url = f"https://buzzheavier.com/api/fs/{quote(directory_id, safe='')}"
    request = Request(
        url,
        headers={"Authorization": f"Bearer {token}"},
        method="GET",
    )
    try:
        with urlopen(request, timeout=60) as response:
            payload = json.load(response)
    except (HTTPError, URLError, TimeoutError, json.JSONDecodeError) as exc:
        raise RuntimeError(f"Could not verify the uploaded file in BuzzHeavier: {exc}") from exc

    children = payload.get("data", {}).get("children", [])
    for item in children:
        if item.get("name") == file_name and item.get("id"):
            return str(item["id"])

    raise RuntimeError(
        f"Upload returned no file ID, and {file_name!r} was not found "
        f"in BuzzHeavier directory {directory_id!r}."
    )


def upload_file(token: str, directory_id: str, file_path: Path) -> str:
    if not token:
        raise ValueError("The BUZZHEAVIER_ID Actions secret is empty or missing.")
    if not directory_id:
        raise ValueError("The DIR Actions secret is empty or missing.")
    if not file_path.is_file():
        raise FileNotFoundError(f"ISO file does not exist: {file_path}")

    file_name = file_path.name
    if len(file_name) > 500:
        raise ValueError("BuzzHeavier file names must not exceed 500 characters.")

    upload_url = (
        "https://w.buzzheavier.com/"
        f"{quote(directory_id, safe='')}/{quote(file_name, safe='')}"
    )
    command = [
        "curl",
        "--fail-with-body",
        "--show-error",
        "--silent",
        "--progress-bar",
        "--connect-timeout",
        "30",
        "--upload-file",
        str(file_path),
        "--header",
        f"Authorization: Bearer {token}",
        upload_url,
    ]

    try:
        result = subprocess.run(
            command,
            check=False,
            stdout=subprocess.PIPE,
            text=True,
            encoding="utf-8",
        )
    except FileNotFoundError as exc:
        raise RuntimeError("curl is required but was not found on the runner.") from exc

    if result.returncode != 0:
        details = result.stdout.strip()
        suffix = f" Response: {details[:1000]}" if details else ""
        raise RuntimeError(
            f"BuzzHeavier upload failed (curl exit code {result.returncode}).{suffix}"
        )

    file_id = None
    try:
        payload = json.loads(result.stdout)
        if isinstance(payload, dict):
            file_id = payload.get("id")
            if not file_id and isinstance(payload.get("data"), dict):
                file_id = payload["data"].get("id")
    except json.JSONDecodeError:
        # Some server responses may omit the JSON body. Resolve the file ID
        # through the same directory listing API used by the existing client.
        pass

    if not file_id:
        file_id = lookup_file_id(token, directory_id, file_name)

    file_id = str(file_id)
    if not re.fullmatch(r"[A-Za-z0-9_-]+", file_id):
        raise RuntimeError("BuzzHeavier returned an invalid file ID.")

    # Keep the same download URL format used by the existing BuzzHeavier client.
    return f"https://ts.buzzheavier.com/d/{file_id}"


def append_summary(content: str) -> None:
    summary_path = os.environ.get("GITHUB_STEP_SUMMARY")
    if summary_path:
        with open(summary_path, "a", encoding="utf-8") as summary:
            summary.write(content)
            summary.write("\n")


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Upload a NixOS Live ISO to a BuzzHeavier directory."
    )
    parser.add_argument("bzid", help="BuzzHeavier account ID / bearer token")
    parser.add_argument("dir_id", help="Target BuzzHeavier directory ID")
    parser.add_argument("file_path", type=Path, help="ISO file to upload")
    args = parser.parse_args()

    try:
        download_url = upload_file(args.bzid, args.dir_id, args.file_path)
        size_gib = args.file_path.stat().st_size / (1024 ** 3)
        append_summary(
            "## BuzzHeavier 上传\n\n"
            f"- 文件：{args.file_path.name}\n"
            f"- 大小：{size_gib:.2f} GiB\n"
            f"- 下载链接：[在 BuzzHeavier 下载]({download_url})\n"
        )
        print(f"BuzzHeavier download URL: {download_url}")
        return 0
    except Exception as exc:
        message = str(exc)
        append_summary(
            "## BuzzHeavier 上传\n\n"
            f"- 上传失败：{message.replace(chr(96), chr(39))}\n"
            "- GitHub Actions Artifact 仍可用于下载本次 ISO。\n"
        )
        print(f"BuzzHeavier upload failed: {message}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
