"""
RaccoonNest public status page.

A tiny FastAPI app that serves a single dark-themed page with:
  - The raccoon ASCII + RaccoonNest title
  - Box name, location
  - Safe live stats: uptime, CPU%, RAM%, disk%, Tailscale online indicator
  - Link to the public repo

Never exposes: internal IPs, software versions, service URLs, container names,
log contents, or anything that would help an attacker fingerprint the box.

Deploy one instance per box:
  - raccoonnest-main:3050 → raccoonnest-main.<primary-domain>
  - raccoonnest-ai-1:3050 → raccoonnest-ai-1.<primary-domain>
"""

import os
import socket
import subprocess
import time
from pathlib import Path

from fastapi import FastAPI
from fastapi.responses import HTMLResponse
import psutil

app = FastAPI(title="RaccoonNest Status", docs_url=None, redoc_url=None, openapi_url=None)

HOSTNAME = socket.gethostname()
LOCATION = os.getenv("RACCOONNEST_LOCATION", "Your City, CC")
DATA_PATH = os.getenv("RACCOONNEST_DATA_PATH", "/mnt/data")
REPO_URL = os.getenv("RACCOONNEST_REPO_URL", "https://github.com/timborovkov/raccoon-nest")
ASCII_DIR = Path(os.getenv("RACCOONNEST_ASCII_DIR", "/app/ascii"))

_cache = {"html": None, "fetched_at": 0.0}
CACHE_TTL = 60.0  # seconds


def read_text(path: Path) -> str:
    try:
        return path.read_text()
    except (FileNotFoundError, PermissionError):
        return ""


def tailscale_online() -> bool:
    """Check whether Tailscale is reporting online status."""
    try:
        result = subprocess.run(
            ["tailscale", "status"],
            capture_output=True, text=True, timeout=2,
        )
        return result.returncode == 0 and "offline" not in result.stdout.lower()
    except (FileNotFoundError, subprocess.TimeoutExpired):
        return False


def collect_stats() -> dict:
    uptime_seconds = time.time() - psutil.boot_time()
    uptime_days = uptime_seconds / 86400

    disk_percent = 0.0
    if Path(DATA_PATH).exists():
        try:
            disk_percent = psutil.disk_usage(DATA_PATH).percent
        except (PermissionError, FileNotFoundError):
            pass

    return {
        "hostname": HOSTNAME,
        "location": LOCATION,
        "uptime_days": f"{uptime_days:.1f}",
        "cpu_percent": psutil.cpu_percent(interval=0.3),
        "mem_percent": psutil.virtual_memory().percent,
        "disk_percent": f"{disk_percent:.1f}",
        "tailscale": "online" if tailscale_online() else "offline",
        "repo_url": REPO_URL,
    }


def render_html(stats: dict, raccoon: str, title: str) -> str:
    return f"""<!doctype html>
<html lang="en">
<head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="robots" content="noindex,nofollow">
    <title>{stats['hostname']} · RaccoonNest</title>
    <style>
        * {{ box-sizing: border-box; }}
        html, body {{
            margin: 0; padding: 0;
            background: #0a0a0a; color: #e0e0e0;
            font-family: 'SF Mono', 'Menlo', 'Consolas', 'Courier New', monospace;
            font-size: 13px;
            line-height: 1.5;
            min-height: 100vh;
        }}
        .wrap {{
            max-width: 900px;
            margin: 0 auto;
            padding: 1.5rem;
        }}
        pre {{
            color: #8a8a8a;
            font-size: 8px;
            line-height: 1.1;
            margin: 0;
            white-space: pre;
            overflow-x: auto;
        }}
        pre.title {{
            color: #7fdbff;
            font-size: 11px;
            line-height: 1.0;
            margin-top: 1rem;
        }}
        h1 {{
            font-size: 14px;
            margin: 1rem 0 0.2rem;
            font-weight: 600;
        }}
        .stats {{
            margin-top: 2rem;
            border-top: 1px solid #222;
            padding-top: 1rem;
        }}
        .stat {{
            display: flex;
            justify-content: space-between;
            padding: 0.3rem 0;
            border-bottom: 1px dashed #1a1a1a;
        }}
        .label {{ color: #666; }}
        .value {{ color: #7fdbff; }}
        .value.ok {{ color: #3fc56b; }}
        .value.warn {{ color: #e5c07b; }}
        .value.alert {{ color: #e06c75; }}
        a {{ color: #7fdbff; text-decoration: none; border-bottom: 1px dotted #7fdbff; }}
        a:hover {{ color: #a5e3ff; border-bottom-color: #a5e3ff; }}
        .foot {{ margin-top: 2rem; color: #555; font-size: 11px; }}
    </style>
</head>
<body>
<div class="wrap">
    <pre>{raccoon}</pre>
    <pre class="title">{title}</pre>
    <h1>{stats['hostname']}</h1>
    <div class="stats">
        <div class="stat"><span class="label">location</span><span class="value">{stats['location']}</span></div>
        <div class="stat"><span class="label">uptime</span><span class="value">{stats['uptime_days']} days</span></div>
        <div class="stat"><span class="label">cpu</span><span class="value {stat_color(stats['cpu_percent'])}">{stats['cpu_percent']}%</span></div>
        <div class="stat"><span class="label">memory</span><span class="value {stat_color(stats['mem_percent'])}">{stats['mem_percent']}%</span></div>
        <div class="stat"><span class="label">disk (data)</span><span class="value {stat_color(float(stats['disk_percent']))}">{stats['disk_percent']}%</span></div>
        <div class="stat"><span class="label">tailscale</span><span class="value {'ok' if stats['tailscale'] == 'online' else 'alert'}">{stats['tailscale']}</span></div>
    </div>
    <div class="foot">
        repo: <a href="{stats['repo_url']}">{stats['repo_url']}</a>
    </div>
</div>
</body>
</html>"""


def stat_color(pct: float) -> str:
    if pct >= 85:
        return "alert"
    if pct >= 70:
        return "warn"
    return "ok"


@app.get("/", response_class=HTMLResponse)
def index():
    now = time.time()
    if _cache["html"] and now - _cache["fetched_at"] < CACHE_TTL:
        return _cache["html"]

    raccoon = read_text(ASCII_DIR / "raccoon.txt") or "( raccoon ascii unavailable )"
    title = read_text(ASCII_DIR / "raccoonnest-title.txt") or "RaccoonNest"
    stats = collect_stats()

    html = render_html(stats, raccoon, title)
    _cache["html"] = html
    _cache["fetched_at"] = now
    return html


@app.get("/healthz")
def healthz():
    return {"status": "ok", "hostname": HOSTNAME}
