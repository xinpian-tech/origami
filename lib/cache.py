"""Shared Nixbot cache validation and environment setup for Origami."""

from __future__ import annotations

import os
import re
import shutil
import sys

CA_BUNDLE = "@caBundle@"
TOKEN_SCRIPT = "@tokenScript@"

_HTTPS_URL_RE = re.compile(r"\Ahttps://[^\s/]+(?:/[^\s]*)?\Z")
_STORE_PATH_RE = re.compile(
    r"\A/nix/store/[0-9abcdfghijklmnpqrsvwxyz]{32}-[a-zA-Z0-9+._?=-]+\Z"
)


def fail(message: str, code: int = 1) -> None:
    print(message, file=sys.stderr)
    raise SystemExit(code)


def is_store_path(value: str) -> bool:
    return _STORE_PATH_RE.fullmatch(value) is not None


def setup_context() -> tuple[list[str], dict[str, str]]:
    """Validate Nixbot cache env and return (niks3 auth args, child env)."""
    cache = os.environ.get("ORIGAMI_CACHE", "")
    if not cache:
        fail("Set ORIGAMI_CACHE to the HTTPS URL of the niks3 cache", 1)
    if _HTTPS_URL_RE.fullmatch(cache) is None:
        fail("Expected an HTTPS cache URL", 2)

    if (
        not os.environ.get("NIXBOT_ID_TOKEN_REQUEST_URL")
        or not os.environ.get("NIXBOT_ID_TOKEN_REQUEST_TOKEN")
        or shutil.which("nixbot-id-token") is None
    ):
        fail("Run this command inside a Nixbot effect with the cache audience", 1)

    env = os.environ.copy()
    env["ORIGAMI_AUDIENCE"] = env.get("ORIGAMI_AUDIENCE") or cache
    env["SSL_CERT_FILE"] = CA_BUNDLE
    env["NIX_SSL_CERT_FILE"] = CA_BUNDLE

    auth = ["--server-url", cache, "--auth-token-script", TOKEN_SCRIPT]
    return auth, env
