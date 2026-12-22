#!/usr/bin/env python3
"""Wire up local Jackett, FlareSolverr and qBittorrent's Jackett search plugin."""

from __future__ import annotations

import json
import os
import pwd
import stat
import tempfile
import time
from pathlib import Path
from urllib.parse import urlencode
from urllib.request import Request, urlopen

JACKETT_DATA_DIR = Path(os.environ["JACKETT_DATA_DIR"])
SERVER_CONFIG = JACKETT_DATA_DIR / "ServerConfig.json"
JACKETT_URL = os.environ.get("JACKETT_URL", "http://127.0.0.1:9117").rstrip("/")
FLARESOLVERR_URL = os.environ.get("FLARESOLVERR_URL", "http://127.0.0.1:8191").rstrip("/")
FLARESOLVERR_ENABLED = os.environ.get("FLARESOLVERR_ENABLED", "1") == "1"
QBT_USER = os.environ.get("QBT_USER", "nixos")
QBT_HOME = Path(os.environ.get("QBT_HOME", "/home/nixos"))
QBT_ENGINE_DIR = QBT_HOME / ".local/share/qBittorrent/nova3/engines"
QBT_CONFIG_FILE = QBT_HOME / ".config/qBittorrent/qBittorrent.conf"
JACKETT_PLUGIN_SOURCE = Path(os.environ["JACKETT_PLUGIN_SOURCE"])
API_KEY = ""


def authenticated_url(path: str) -> str:
    if not API_KEY:
        raise RuntimeError("Jackett API key has not been loaded.")
    url = JACKETT_URL + path
    return url + ("&" if "?" in url else "?") + urlencode({"apikey": API_KEY})


def http_get(path: str, timeout: int = 5) -> bytes:
    request = Request(authenticated_url(path), headers={"Accept": "application/json"})
    with urlopen(request, timeout=timeout) as response:
        return response.read()


def jackett_json(path: str, method: str = "GET", payload=None, timeout: int = 10):
    body = None if payload is None else json.dumps(payload).encode("utf-8")
    request = Request(
        authenticated_url(path),
        data=body,
        method=method,
        headers={"Accept": "application/json", "Content-Type": "application/json"},
    )
    with urlopen(request, timeout=timeout) as response:
        raw = response.read()
        if not raw:
            return None
        return json.loads(raw.decode("utf-8"))


def wait_for_jackett(timeout: int = 300) -> None:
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
            http_get("/api/v2.0/indexers", timeout=3)
            return
        except Exception as error:  # Jackett may still be starting or rewriting its config.
            last_error = error
        time.sleep(2)
    raise RuntimeError(f"Jackett did not become ready: {last_error}")


def atomic_write(path: Path, content: bytes, mode: int, uid: int, gid: int) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, temp_name = tempfile.mkstemp(prefix=f".{path.name}.", dir=str(path.parent))
    try:
        with os.fdopen(fd, "wb") as stream:
            stream.write(content)
            stream.flush()
            os.fsync(stream.fileno())
            file_stat = os.fstat(stream.fileno())
            if file_stat.st_uid != uid or file_stat.st_gid != gid:
                if os.geteuid() != 0:
                    raise PermissionError(
                        f"Temporary file ownership mismatch for {path}: "
                        f"{file_stat.st_uid}:{file_stat.st_gid}, expected {uid}:{gid}."
                    )
                os.fchown(stream.fileno(), uid, gid)
            os.fchmod(stream.fileno(), mode)
        os.replace(temp_name, path)
    except Exception:
        try:
            os.unlink(temp_name)
        except FileNotFoundError:
            pass
        raise


def ensure_owned_directory(path: Path, uid: int, gid: int, mode: int = 0o700) -> None:
    # This function runs after the service has dropped root. Reject symlinks
    # and unexpected ownership instead of following paths or changing owners.
    if path.is_symlink():
        raise PermissionError(f"Refusing symlinked qBittorrent directory: {path}")
    path.mkdir(parents=True, exist_ok=True)
    info = path.lstat()
    if not stat.S_ISDIR(info.st_mode):
        raise NotADirectoryError(f"Not a directory: {path}")
    if info.st_uid != uid or info.st_gid != gid:
        raise PermissionError(
            f"Unexpected ownership for {path}: {info.st_uid}:{info.st_gid}, expected {uid}:{gid}."
        )
    os.chmod(path, mode)


def update_flaresolverr_url() -> None:
    """Configure FlareSolverr through Jackett's own API (no service restart)."""
    if not FLARESOLVERR_ENABLED:
        return

    config = jackett_json("/api/v2.0/server/config")
    url_key = "flaresolverrurl" if "flaresolverrurl" in config else "FlareSolverrUrl"
    timeout_key = (
        "flaresolverr_maxtimeout"
        if "flaresolverr_maxtimeout" in config
        else "FlareSolverrMaxTimeout"
    )
    if config.get(url_key, "").rstrip("/") == FLARESOLVERR_URL:
        print("Jackett: FlareSolverr URL already configured.")
        return

    config[url_key] = FLARESOLVERR_URL
    config.setdefault(timeout_key, 60000)
    print("Jackett: configuring FlareSolverr through the server configuration API...")
    try:
        jackett_json("/api/v2.0/server/config", method="POST", payload=config, timeout=30)
    except Exception:
        # Jackett restarts its web host after changing FlareSolverr settings;
        # the connection may close before the HTTP response is delivered.
        pass

    deadline = time.monotonic() + 90
    last_error: Exception | None = None
    while time.monotonic() < deadline:
        try:
            current = jackett_json("/api/v2.0/server/config", timeout=5)
            current_url = current.get(url_key, "").rstrip("/")
            if current_url == FLARESOLVERR_URL:
                print("Jackett: FlareSolverr configured.")
                return
        except Exception as error:
            last_error = error
        time.sleep(2)
    raise RuntimeError(f"Jackett did not apply the FlareSolverr URL: {last_error}")


def is_qbittorrent_running(uid: int) -> bool:
    """Avoid replacing qBittorrent's live settings file while its process is active."""
    for process in Path("/proc").iterdir():
        if not process.name.isdigit():
            continue
        try:
            if process.stat().st_uid != uid:
                continue
            command = (process / "cmdline").read_bytes().replace(b"\0", b" ").lower()
            comm = (process / "comm").read_text(encoding="utf-8").strip().lower()
            if "qbittorrent" in comm or b"qbittorrent" in command:
                return True
        except (FileNotFoundError, PermissionError, ProcessLookupError):
            continue
    return False


def set_qbittorrent_search_enabled(uid: int, gid: int) -> None:
    """Enable QSettings key Preferences/Search/SearchEnabled in Qt's INI file."""
    ensure_owned_directory(QBT_HOME / ".config", uid, gid)
    ensure_owned_directory(QBT_CONFIG_FILE.parent, uid, gid)

    lines = QBT_CONFIG_FILE.read_text(encoding="utf-8").splitlines() if QBT_CONFIG_FILE.exists() else []
    output: list[str] = []
    in_preferences = False
    found = False
    has_preferences = False

    for line in lines:
        stripped = line.strip()
        if stripped.startswith("[") and stripped.endswith("]"):
            if in_preferences and not found:
                output.append(r"Search\SearchEnabled=true")
                found = True
            in_preferences = stripped == "[Preferences]"
            has_preferences = has_preferences or in_preferences
            output.append(line)
            continue

        if in_preferences and "=" in line:
            key = line.split("=", 1)[0].strip()
            if key == r"Search\SearchEnabled":
                output.append(r"Search\SearchEnabled=true")
                found = True
                continue
        output.append(line)

    if in_preferences and not found:
        output.append(r"Search\SearchEnabled=true")
        found = True
    if not has_preferences:
        if output and output[-1] != "":
            output.append("")
        output.extend(["[Preferences]", r"Search\SearchEnabled=true"])

    content = ("\n".join(output).rstrip() + "\n").encode("utf-8")
    if QBT_CONFIG_FILE.exists() and QBT_CONFIG_FILE.read_bytes() == content:
        print("qBittorrent: search is already enabled; settings file unchanged.")
        return
    if is_qbittorrent_running(uid):
        print(
            "qBittorrent: settings need an update, but the application is running; "
            "deferring the write until the next bootstrap."
        )
        return
    atomic_write(QBT_CONFIG_FILE, content, 0o600, uid, gid)
    print("qBittorrent: enabled search in the user configuration.")


def drop_privileges(user_name: str) -> None:
    """Drop root after reading Jackett's protected API key and before user-file writes."""
    user = pwd.getpwnam(user_name)
    if os.geteuid() == 0:
        os.initgroups(user.pw_name, user.pw_gid)
        os.setgid(user.pw_gid)
        os.setuid(user.pw_uid)
    elif os.geteuid() != user.pw_uid:
        raise PermissionError(
            f"Bootstrap must run as root or as {user_name}; current uid={os.geteuid()}."
        )


def install_qbittorrent_plugin(api_key: str) -> None:
    user = pwd.getpwnam(QBT_USER)
    uid, gid = user.pw_uid, user.pw_gid

    # Create the XDG paths as the desktop user. qBittorrent keeps jackett.json
    # next to jackett.py, so this directory must remain writable.
    for directory in (
        QBT_HOME / ".local",
        QBT_HOME / ".local/share",
        QBT_HOME / ".local/share/qBittorrent",
        QBT_HOME / ".local/share/qBittorrent/nova3",
        QBT_ENGINE_DIR,
    ):
        ensure_owned_directory(directory, uid, gid)

    if not JACKETT_PLUGIN_SOURCE.is_file():
        raise RuntimeError(f"Missing Jackett search plugin: {JACKETT_PLUGIN_SOURCE}")

    plugin_target = QBT_ENGINE_DIR / "jackett.py"
    plugin_bytes = JACKETT_PLUGIN_SOURCE.read_bytes()
    if not plugin_target.exists() or plugin_target.read_bytes() != plugin_bytes:
        atomic_write(plugin_target, plugin_bytes, 0o644, uid, gid)
        print("qBittorrent: installed/updated jackett.py.")
    else:
        print("qBittorrent: jackett.py is current.")

    # The upstream search-plugins repository is GPL-2.0; ship its notice
    # alongside the copied engine rather than relying only on the store source.
    plugin_license_source = JACKETT_PLUGIN_SOURCE.parents[2] / "LICENSE"
    if not plugin_license_source.is_file():
        raise RuntimeError(f"Missing upstream search-plugin license: {plugin_license_source}")
    license_target = QBT_ENGINE_DIR / "LICENSE"
    license_bytes = plugin_license_source.read_bytes()
    if not license_target.exists() or license_target.read_bytes() != license_bytes:
        atomic_write(license_target, license_bytes, 0o644, uid, gid)

    plugin_config = {
        "api_key": api_key,
        "url": JACKETT_URL,
        "tracker_first": False,
        "thread_count": 20,
    }
    config_bytes = (json.dumps(plugin_config, indent=2) + "\n").encode("utf-8")
    config_target = QBT_ENGINE_DIR / "jackett.json"
    if not config_target.exists() or config_target.read_bytes() != config_bytes:
        atomic_write(config_target, config_bytes, 0o600, uid, gid)
        print("qBittorrent: synchronized Jackett API key and plugin settings.")
    else:
        print("qBittorrent: Jackett plugin settings are current.")

    set_qbittorrent_search_enabled(uid, gid)


def main() -> None:
    wait_for_jackett()
    try:
        update_flaresolverr_url()
    except Exception as error:
        # FlareSolverr integration is optional; a failed setting update must
        # not prevent the independent qBittorrent plugin installation.
        print(
            "Warning: unable to configure FlareSolverr in Jackett; "
            f"continuing with qBittorrent setup: {type(error).__name__}: {error}"
        )

    server_config = json.loads(SERVER_CONFIG.read_text(encoding="utf-8"))
    api_key = server_config.get("APIKey", "")
    if not isinstance(api_key, str) or not api_key:
        raise RuntimeError("Jackett ServerConfig.json has no non-empty APIKey.")

    # Jackett's ServerConfig.json is root/service-private. Configure the
    # server first, then drop privileges before touching the interactive user's
    # XDG and qBittorrent files.
    drop_privileges(QBT_USER)
    install_qbittorrent_plugin(api_key)
    print("Download stack bootstrap completed.")


if __name__ == "__main__":
    main()
