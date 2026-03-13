from flask import Flask, request
import requests

app = Flask(__name__)

HOLMES_URL= "http://holmes-gpt-holmes.holmesgpt.svc.cluster.local:80/api/investigate"

@app.route("/alert", methods=["POST"])
def alert():
    data = request.json
    alert = data["alerts"][0]

    payload = {
        "source": "prometheus",
        "title": alert["labels"].get("alertname"),
        "description": alert["annotations"].get("description", "Prometheus alert triggered"),
        "subject": alert["labels"],
        "context": alert
    }

    r = requests.post(HOLMES_URL, json=payload)

    print("Sent to Holmes:", r.status_code)

    return {"status": "forwarded"}

app.run(host="0.0.0.0", port=8080)