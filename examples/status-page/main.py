"""Private status page and liveness check."""

import os
import time
from html import escape
from pathlib import Path

from fastapi import FastAPI
from fastapi.responses import HTMLResponse

app = FastAPI(title="Raccoon Nest status", docs_url=None, redoc_url=None, openapi_url=None)

HOST_LABEL = os.getenv("RACCOONNEST_HOST_LABEL", "Raccoon Nest")
STARTED_AT = time.monotonic()
RACCOON = (Path(__file__).parent / "ascii" / "raccoon.txt")


@app.get("/", response_class=HTMLResponse)
def index() -> str:
    art = RACCOON.read_text(encoding="utf-8") if RACCOON.is_file() else ""
    uptime_minutes = int((time.monotonic() - STARTED_AT) / 60)
    return f"""<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>{escape(HOST_LABEL)} · Status</title>
  <style>
    body {{ font: 1rem system-ui, sans-serif; margin: 2rem auto; max-width: 38rem; padding: 0 1rem; }}
    pre {{ overflow-x: auto; }}
  </style>
</head>
<body>
  <main>
    <h1>{escape(HOST_LABEL)}</h1>
    <p>Status page online. Process uptime {uptime_minutes} min.</p>
    <pre aria-hidden="true">{escape(art)}</pre>
  </main>
</body>
</html>"""


@app.get("/healthz")
def healthz() -> dict[str, str]:
    return {"status": "ok"}
