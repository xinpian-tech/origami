#!@python3@ -I
"""Send a Nixbot build_finished notification to Telegram."""

import http.client
import json
import os
import ssl
import sys
from pathlib import Path


def message(event, project, extra):
    build = event["build"]
    status = build["status"]
    icon = {"succeeded": "✅", "failed": "❌"}[status]
    ref = build.get("branch") or "detached"
    if pr := event.get("pullRequest"):
        ref = f"PR #{pr['number']} ({pr['headRef']})"

    lines = [
        f"{icon} {project} #{build['number']} {status}",
        f"{ref} · {build['rev'][:12]}",
        build["url"],
    ]
    if extra:
        lines.append(extra)
    if failed := build.get("failedAttrs"):
        lines.append("Failed attributes")
        lines.extend(f"• {name}" for name in failed)

    # Keep the build link even when many attributes fail.
    text = "\n".join(lines)
    return text if len(text) <= 4096 else text[:4095] + "…"


def send(config, text):
    payload = {
        "chat_id": config["chatId"],
        "text": text,
        "link_preview_options": {"is_disabled": True},
    }
    if config.get("messageThreadId") is not None:
        payload["message_thread_id"] = config["messageThreadId"]

    # Keep the token out of process arguments and never follow redirects.
    connection = http.client.HTTPSConnection(
        "api.telegram.org",
        timeout=15,
        context=ssl.create_default_context(cafile="@caBundle@"),
    )
    try:
        connection.request(
            "POST",
            f"/bot{config['botToken']}/sendMessage",
            body=json.dumps(payload),
            headers={"Content-Type": "application/json"},
        )
        response = connection.getresponse()
        body = json.load(response)
        if (
            response.status != 200
            or not isinstance(body, dict)
            or body.get("ok") is not True
        ):
            raise SystemExit(
                f"Telegram rejected the notification (HTTP {response.status})"
            )
    finally:
        connection.close()


def main():
    if os.environ.get("NIXBOT_EVENT_KIND") != "build_finished":
        raise SystemExit("notify-telegram requires a Nixbot build_finished event")
    if len(sys.argv) > 2:
        raise SystemExit("Usage: notify-telegram [EXTRA_TEXT]")
    try:
        event = json.loads(Path(os.environ["NIXBOT_EVENT_JSON"]).read_bytes())
        secrets = json.loads(Path(os.environ["HERCULES_CI_SECRETS_JSON"]).read_bytes())
        config = secrets["telegram"]["data"]
        if not config["botToken"] or not config["chatId"]:
            raise ValueError
        project = os.environ.get("HERCULES_CI_PROJECT_PATH", "Nixbot")
        text = message(event, project, sys.argv[1] if len(sys.argv) == 2 else "")
    except (KeyError, ValueError, TypeError, OSError):
        raise SystemExit("Invalid Nixbot build event or Telegram secret") from None
    try:
        send(config, text)
    except (OSError, http.client.HTTPException, ValueError):
        # HTTP exception messages can include the request path or response.
        raise SystemExit("Telegram notification failed") from None


if __name__ == "__main__":
    main()
