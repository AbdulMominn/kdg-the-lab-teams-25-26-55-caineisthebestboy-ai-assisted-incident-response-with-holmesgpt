from flask import Flask, request
import requests
import logging
import time
from datetime import datetime

app = Flask(__name__)

logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)

HOLMES_URL = "http://holmes-gpt-holmes.holmesgpt.svc.cluster.local:80/api/investigate"
SLACK_WEBHOOK = "https://hooks.slack.com/services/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"

# Deduplication cache
investigation_cache = {}
CACHE_TTL = 300  # 5 minutes

# Alerts to skip
SKIP_ALERTS = {
    'Watchdog',
    'InfoInhibitor',
    'KubeSchedulerDown',
    'KubeControllerManagerDown',
    'KubeProxyDown',
    'TargetDown',
}

@app.route("/health", methods=["GET"])
def health():
    return {"status": "healthy", "cache_size": len(investigation_cache)}, 200

@app.route("/alert", methods=["POST"])
def alert():
    data = request.json

    if not data or "alerts" not in data:
        logging.error("Invalid payload: no alerts found")
        return {"status": "error", "message": "No alerts in payload"}, 400

    total_alerts = len(data["alerts"])
    processed_count = 0
    skipped_count = 0

    logging.info("=" * 80)
    logging.info(f"Received {total_alerts} alert(s) from Alertmanager")

    for idx, alert in enumerate(data["alerts"], 1):
        # Skip resolved alerts
        if alert.get("status") != "firing":
            logging.info(f"[{idx}/{total_alerts}] Skipping resolved alert")
            skipped_count += 1
            continue

        alertname = alert["labels"].get("alertname", "Unknown")
        namespace = alert["labels"].get("namespace", "N/A")
        pod_name = alert["labels"].get("pod", "N/A")

        logging.info(f"[{idx}/{total_alerts}] Alert: {alertname} | Pod: {pod_name} | Namespace: {namespace}")

        # Skip unwanted alerts
        if alertname in SKIP_ALERTS:
            logging.info(f"[{idx}/{total_alerts}] ⏭️  Skipping {alertname} (in skip list)")
            skipped_count += 1
            continue

        # Deduplication check
        cache_key = f"{namespace}_{pod_name}_{alertname}"
        now = time.time()

        if cache_key in investigation_cache:
            last_investigation = investigation_cache[cache_key]
            time_since = int(now - last_investigation)

            if time_since < CACHE_TTL:
                logging.info(f"[{idx}/{total_alerts}] ⏭️  Skipping duplicate: {alertname} for {pod_name} "
                             f"(investigated {time_since}s ago)")
                skipped_count += 1
                continue

        # Build payload for HolmesGPT
        payload = {
            "source": "prometheus",
            "title": alertname,
            "description": alert["annotations"].get("description", "Prometheus alert triggered"),
            "subject": alert["labels"],
            "context": alert
        }

        try:
            # Send to HolmesGPT
            logging.info(f"[{idx}/{total_alerts}] 🔍 Sending to HolmesGPT...")
            r = requests.post(HOLMES_URL, json=payload, timeout=120)
            r.raise_for_status()

            response_json = r.json()
            analysis = response_json.get("analysis", "No analysis returned")

            logging.info(f"[{idx}/{total_alerts}] ✅ Analysis received ({len(analysis)} chars)")

            # Format Slack message
            slack_text = f"""🔍 *HolmesGPT Analysis for {alertname}*
            *Pod*: `{pod_name}`
            *Namespace*: `{namespace}`
            *Time*: {datetime.now().strftime('%H:%M:%S')}
                
            {analysis}
            """

            slack_payload = {"text": slack_text}
            slack_response = requests.post(SLACK_WEBHOOK, json=slack_payload, timeout=10)

            if slack_response.status_code != 200:
                logging.error(f"[{idx}/{total_alerts}] ❌ Slack failed: {slack_response.status_code}")
            else:
                logging.info(f"[{idx}/{total_alerts}] ✅ Sent to Slack successfully")
                processed_count += 1
                investigation_cache[cache_key] = now

        except Exception as e:
            logging.error(f"[{idx}/{total_alerts}] ❌ Error: {str(e)}")

    logging.info(f"Batch complete: {processed_count} processed, {skipped_count} skipped out of {total_alerts} total")
    logging.info("=" * 80)

    return {
        "status": "success",
        "total": total_alerts,
        "processed": processed_count,
        "skipped": skipped_count
    }, 200

if __name__ == "__main__":
    logging.info("🚀 Starting Holmes Adapter...")
    logging.info(f"Holmes URL: {HOLMES_URL}")
    logging.info(f"Cache TTL: {CACHE_TTL} seconds")
    logging.info(f"Skipping: {SKIP_ALERTS}")
    app.run(host="0.0.0.0", port=8080)