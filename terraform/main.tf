


############################
# NAMESPACE
############################

resource "kubernetes_namespace_v1" "test-apps" {
  metadata {
    name = var.testing_namespace_v1
  }
}

resource "kubernetes_namespace_v1" "monitoring" {
  metadata {
    name = var.monitoring_namespace_v1
  }
}

resource "kubernetes_namespace_v1" "holmes" {
  metadata {
    name = var.holmesgpt_namespace_v1
  }
}

############################
# SECRETS
############################


data "google_secret_manager_secret_version" "gemini" {
  secret  = var.gemini_secret_name
  version = "2"
}

resource "kubernetes_secret_v1" "holmes_secret" {
  metadata {
    name      = "holmes-secrets"
    namespace = kubernetes_namespace_v1.holmes.metadata[0].name
  }

  data = {
    "gemini-api-key" = data.google_secret_manager_secret_version.gemini.secret_data
  }

  type = "Opaque"
}

resource "kubernetes_secret_v1" "alertmanager_config" {
  metadata {
    name      = "alertmanager-config"
    namespace = kubernetes_namespace_v1.monitoring.metadata[0].name
  }

  data = {
    "alertmanager.yaml" = file("${path.module}/${var.monitoring_yaml_path}/alertmanager.yaml")
  }

  type = "Opaque"
}

############################
# DEPLOYMENT
############################

resource "kubernetes_manifest" "test_apps" {
  # Loops/Scans for all .yaml files in the folder
  for_each = fileset("${path.module}/${var.test_yaml_path}", "*.yaml")

  # Decodes the existing YAML files into HCL
  manifest = yamldecode(templatefile("${path.module}/${var.test_yaml_path}/${each.value}", {
    namespace = kubernetes_namespace_v1.test-apps.metadata[0].name
  }))

  # Makes sure that the ns exists
  depends_on = [kubernetes_namespace_v1.test-apps]
}



resource "helm_release" "kube_prometheus_stack" {
  name       = "lab-project"
  namespace  = kubernetes_namespace_v1.monitoring.metadata[0].name

  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  version = "82.4.3"
  timeout = 900  # 15 mins
  wait    = true


  values = [
    file("${path.module}/${var.monitoring_yaml_path}/values.yaml")
  ]

  depends_on = [
    kubernetes_namespace_v1.monitoring,
    kubernetes_secret_v1.alertmanager_config
  ]
}

resource "helm_release" "holmes" {
  name       = "holmes-gpt"
  namespace  = kubernetes_namespace_v1.holmes.metadata[0].name

  repository = "https://robusta-charts.storage.googleapis.com"
  chart      = "holmes"
  version = "0.20.4-alpha"

  timeout = 900
  wait    = true

  values = [
    file("${path.module}/${var.holmes_yaml_path}/values.yaml")
  ]

  depends_on = [
    kubernetes_namespace_v1.holmes,
    kubernetes_secret_v1.holmes_secret,
  ]
}

resource "kubernetes_manifest" "adapter_deployment" {
  manifest = yamldecode(file("${path.module}/${var.holmes_yaml_path}/holmesgpt-adapter.yaml"))
}


############################
# SERVICE (to expose pods)
############################
resource "kubernetes_manifest" "adapter_service" {
  manifest = yamldecode(file("${path.module}/${var.holmes_yaml_path}/adapter-service.yaml"))
}