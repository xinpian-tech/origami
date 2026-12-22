#!@python3@ -I
"""Upload closures and update niks3 release pins with rollback support."""

from __future__ import annotations

import json
import re
import subprocess
import sys

import origami_cache

NIKS3 = "@niks3@"
PUBLISH_CACHE = "@publishCache@"

_PIN_NAME_RE = re.compile(r"\A[a-zA-Z0-9_][a-zA-Z0-9._-]*\Z")


def parse_manifest(raw_json: str, *, previous: bool) -> list[tuple[str, str]]:
    try:
        data = json.loads(raw_json)
    except ValueError:
        origami_cache.fail("Expected a JSON object mapping pins to store paths", 2)

    if not isinstance(data, dict) or not data:
        origami_cache.fail("Expected a nonempty pin map", 2)

    max_len = 247 if previous else 256
    entries: list[tuple[str, str]] = []
    for pin in sorted(data):
        path = data[pin]
        if (
            not isinstance(path, str)
            or not origami_cache.is_store_path(path)
            or _PIN_NAME_RE.fullmatch(pin) is None
            or len(pin) > max_len
            or (previous and f"{pin}-previous" in data)
        ):
            origami_cache.fail("Invalid or overlapping pin", 2)
        entries.append((pin, path))
    return entries


def fetch_pins(auth: list[str], env: dict[str, str]) -> dict[str, str]:
    result = subprocess.run(
        [NIKS3, "pins", "list", *auth, "--json"],
        env=env,
        stdout=subprocess.PIPE,
        text=True,
        check=False,
    )
    if result.returncode != 0:
        raise SystemExit(result.returncode)

    try:
        data = json.loads(result.stdout)
    except ValueError:
        origami_cache.fail("Invalid pin list", 1)

    if not isinstance(data, list):
        origami_cache.fail("Invalid pin list", 1)

    pins: dict[str, str] = {}
    for item in data:
        if not isinstance(item, dict):
            origami_cache.fail("Invalid pin entry", 1)
        name = item.get("name")
        store_path = item.get("store_path")
        if (
            not isinstance(name, str)
            or not isinstance(store_path, str)
            or not store_path.startswith("/nix/store/")
        ):
            origami_cache.fail("Invalid pin entry", 1)
        pins[name] = store_path
    return pins


def create_pin(
    auth: list[str], env: dict[str, str], pin: str, store_path: str
) -> None:
    result = subprocess.run(
        [NIKS3, "pins", "create", *auth, pin, store_path],
        env=env,
        check=False,
    )
    if result.returncode != 0:
        raise SystemExit(result.returncode)


def main() -> None:
    auth, env = origami_cache.setup_context()

    args = sys.argv[1:]
    previous = True
    if args and args[0] == "--no-previous":
        previous = False
        args = args[1:]
    if len(args) != 1:
        origami_cache.fail("Usage: publish-closures [--no-previous] JSON_OBJECT", 2)

    # Check the complete manifest before uploading, including generated rollback names.
    entries = parse_manifest(args[0], previous=previous)

    upload = subprocess.run(
        [PUBLISH_CACHE, *(path for _, path in entries)],
        env=env,
        check=False,
    )
    if upload.returncode != 0:
        raise SystemExit(upload.returncode)

    pins = fetch_pins(auth, env)
    for pin, path in entries:
        current = pins.get(pin)
        if current == path:
            continue
        if previous and current is not None:
            rollback = f"{pin}-previous"
            if pins.get(rollback) != current:
                create_pin(auth, env, rollback, current)
        create_pin(auth, env, pin, path)


if __name__ == "__main__":
    main()
