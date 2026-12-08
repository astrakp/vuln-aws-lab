"""Deliberately vulnerable demo app: SSRF + simulated IMDS.

FOR AUTHORIZED LAB USE ONLY.
- /fetch?url=... fetches an attacker-supplied URL with no allowlist (SSRF).
- /latest/meta-data/* simulates the EC2 IMDSv1 credential endpoint so the
  SSRF impact is demonstrable locally without a real cloud.
"""
from __future__ import annotations

import os
from flask import Flask, request, jsonify, Response
import requests

app = Flask(__name__)

ROLE = os.getenv("DEMO_META_ROLE", "demo-role")
CREDS = {
    "Code": "Success",
    "LastUpdated": "2026-01-01T00:00:00Z",
    "Type": "AWS-HMAC",
    "AccessKeyId": os.getenv("DEMO_ACCESS_KEY_ID", "ASIADEMO"),
    "SecretAccessKey": os.getenv("DEMO_SECRET_ACCESS_KEY", "demosecret"),
    "Token": os.getenv("DEMO_SESSION_TOKEN", "demotoken"),
    "Expiration": "2026-01-01T06:00:00Z",
}


@app.get("/")
def index():
    return jsonify({
        "app": "vuln-aws-lab demo",
        "endpoints": {
            "/fetch?url=URL": "fetch a URL (VULNERABLE: SSRF, no allowlist)",
            "/health": "health check",
        },
        "warning": "Intentionally vulnerable. Authorized lab use only.",
    })


@app.get("/health")
def health():
    return {"ok": True}


@app.get("/fetch")
def fetch():
    # VULN: no scheme/host allowlist, no internal-range block, follows redirects.
    url = request.args.get("url", "")
    if not url:
        return jsonify({"error": "missing url param"}), 400
    try:
        r = requests.get(url, timeout=5, allow_redirects=True)
        body = r.text[:4000]
        return Response(body, status=r.status_code, content_type=r.headers.get("Content-Type", "text/plain"))
    except Exception as e:
        return jsonify({"error": f"{type(e).__name__}: {e}"}), 502


# --- Simulated IMDSv1 (local safe stand-in) ---
@app.get("/latest/meta-data/")
def meta_root():
    return Response("iam/\n", mimetype="text/plain")


@app.get("/latest/meta-data/iam/")
def meta_iam():
    return Response("security-credentials/\n", mimetype="text/plain")


@app.get("/latest/meta-data/iam/security-credentials/")
def meta_roles():
    return Response(f"{ROLE}\n", mimetype="text/plain")


@app.get(f"/latest/meta-data/iam/security-credentials/<role>")
def meta_creds(role: str):
    if role != ROLE:
        return Response("not found", status=404)
    return jsonify(CREDS)


if __name__ == "__main__":
    # Bind 0.0.0.0 inside container; compose publishes to localhost.
    app.run(host="0.0.0.0", port=5000)
