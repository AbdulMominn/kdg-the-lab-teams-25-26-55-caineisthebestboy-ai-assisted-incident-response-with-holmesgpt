# 🤖 AI-Assisted Incident Response with HolmesGPT

This project deploys a full Kubernetes-based observability and automated incident investigation stack using **HolmesGPT**, **Prometheus**, and **Alertmanager** on **Google Kubernetes Engine (GKE)** via Terraform.

It automatically detects alerts, analyzes them using AI, and sends actionable insights directly to Slack.

---

## 🚀 Architecture Overview

- **GKE Cluster**: Provisioned entirely via Terraform.
- **kube-prometheus-stack** for monitoring:
    - Prometheus
    - Alertmanager
    - Grafana
- **HolmesGPT**: AI-powered incident investigation.
- **Custom Flask Adapter**:
    - Receives webhooks from Alertmanager.
    - Formats and sends data to HolmesGPT.
    - Posts the resulting analysis to Slack.

---

## 📁 Project Structure

```text
.
├── kubernetes/
│   ├── namespaces/
│   │   ├── holmesgpt/
│   │   │   ├── adapter-service.yaml
│   │   │   ├── holmesgpt-adapter.yaml
│   │   │   └── values.yaml
│   │   ├── monitoring/
│   │   │   ├── alertmanager.yaml
│   │   │   └── values.yaml
│   │   └── test-apps/
│
├── scripts/
│   ├── Dockerfile
│   ├── adapter.py
│   └── requirements.txt
│
├── terraform/
│   ├── main.tf
│   ├── gke.tf
│   ├── providers.tf
│   ├── variables.tf
│   └── outputs.tf
│
└── README.md
⚙️ Prerequisites
Before you begin, ensure you have the following installed and configured:

Terraform

Google Cloud CLI (gcloud)

kubectl

Helm

A GCP project with billing enabled.

🏗️ Deployment
1. Initialize Terraform
Bash
cd terraform
terraform init
2. Apply Infrastructure
Bash
terraform apply
This command will:

Create a GKE cluster and set up networking.

Deploy the Prometheus monitoring stack.

Deploy HolmesGPT and the Adapter service.

Apply the necessary Kubernetes resources.

🔐 Secrets
The system securely pulls the required API keys from Google Secret Manager.

Secret name (default): openai-api-key

Injected into Kubernetes as: holmes-secrets

🔌 Connect to the Cluster
After the deployment finishes, configure kubectl to interact with your new cluster:

Bash
gcloud container clusters get-credentials terraform-test-cluster \
  --region europe-west1 \
  --project holmesgpt
📊 Access Monitoring Stack
Alertmanager
To view the Alertmanager dashboard:

Bash
kubectl port-forward -n monitoring svc/lab-project-kube-prometheu-alertmanager 9093
Open your browser to: http://localhost:9093

Prometheus
To view the Prometheus dashboard:

Bash
kubectl port-forward -n monitoring svc/lab-project-kube-prometheu-prometheus 9090:9090
Open your browser to: http://localhost:9090

🤖 Adapter Service
The adapter is a custom Flask service that bridges Alertmanager and HolmesGPT.

Key Features:

Webhook Receiver: Receives raw alerts from Alertmanager.

Smart Filtering: Skips noisy/default alerts (e.g., Watchdog, InfoInhibitor).

Deduplication: Implements a 5-minute cache to prevent spamming the AI or Slack.

Slack Integration: Delivers the final, human-readable analysis directly to your Slack channel.

Detailed Logging: Provides full visibility into the alert pipeline.

📜 Viewing Logs
Monitor the services to see alerts being processed in real-time.

Adapter Logs:

Bash
kubectl logs deploy/holmes-adapter -n holmesgpt -f
HolmesGPT Logs:

Bash
kubectl logs deploy/holmes-gpt-holmes -n holmesgpt -f
These logs will show received alerts, triggered investigations, responses from HolmesGPT, and Slack delivery statuses.

🌐 Service Endpoints
The Adapter service exposes the following endpoints:

/health → standard health check.

/alert → receives Alertmanager webhooks.

🐳 Docker
The Adapter container is built using the following Dockerfile:

Dockerfile
FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
COPY adapter.py .

RUN pip install -r requirements.txt

EXPOSE 8080

CMD ["python","adapter.py"]
🔁 Workflow
Detection: Prometheus detects an issue in the cluster.

Routing: Alertmanager routes the alert to the Flask Adapter.

Filtration: Adapter processes, deduplicates, and sends the data to HolmesGPT.

Analysis: HolmesGPT investigates the root cause using AI.

Notification: The final analysis and remediation steps are posted to Slack.

🧩 Customization
You can easily adapt this project to your specific needs by modifying:

Alert Filtering: Adjust the SKIP_ALERTS variable in adapter.py.

Cache Duration: Change the CACHE_TTL in adapter.py to tune deduplication.

Slack Integration: Update the Slack webhook URL.

Helm Values: Tweak configurations for monitoring and HolmesGPT in the /kubernetes manifests.

🛑 Cleanup
To tear down the cluster and destroy all provisioned resources to avoid further GCP charges:

Bash
cd terraform
terraform destroy
📌 Notes
Cost Efficiency: The Terraform configuration uses preemptible nodes to keep experimentation costs low.

Purpose: Designed primarily for learning, testing, and experimentation.

Future Extensions: Can be easily extended to include auto-remediation scripts, integration with incident tracking tools (like Jira/PagerDuty), or multi-cluster support.

🧪 Test Scenarios

Scenario	        File	                              Description
CrashLoop	        crashloopDeployment.yaml	            Exit code 1 crash
OOMKilled	        testOOMDeployment.yaml	                Memory limit exceeded
ImagePullBackOff	pullFailDeployment.yaml	                Invalid image
Init Failure	    initContainerFailDeployment.yaml        Dependency missing
CPU Throttling	    cpuThrottlingDeployment.yaml	        Very low CPU
Disk Full	        DiskFullDeployment.yaml	                Storage exhaustion
Verbose Logs	    logsTestingDeployment.yaml	            10k log lines
Secret Leakage	    secretKeyLeakDeployment.yaml	        Logs secrets
Healthy Baseline	nginxDeployment.yaml	                Control test