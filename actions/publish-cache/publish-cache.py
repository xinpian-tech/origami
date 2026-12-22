#!@python3@ -I
"""Upload Nix store paths to a niks3 cache inside a Nixbot effect."""

from __future__ import annotations

import os
import sys

import origami_cache

NIKS3 = "@niks3@"


def main() -> None:
    auth, env = origami_cache.setup_context()
    paths = sys.argv[1:]
    if not paths:
        origami_cache.fail("Usage: publish-cache STORE_PATH...", 2)
    for path in paths:
        if not origami_cache.is_store_path(path):
            origami_cache.fail("Expected a Nix store path", 2)

    argv = [NIKS3, "push", *auth, "--verify-s3-integrity", *paths]
    os.execve(NIKS3, argv, env)


if __name__ == "__main__":
    main()
