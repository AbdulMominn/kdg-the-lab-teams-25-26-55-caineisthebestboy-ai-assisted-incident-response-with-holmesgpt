terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "7.21.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "3.0.1"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "3.1.1"
    }
  }
}

provider "google" {
  project = var.project_id
  region = var.region
  zone = var.zone
}

resource "google_compute_network" "vpc_network" {
  name = "terraform-network"
}
# FOR GCP
data "google_client_config" "provider" {}


provider "kubernetes" {
  host = "https://${google_container_cluster.test_cluster.endpoint}"
  token = data.google_client_config.provider.access_token
  cluster_ca_certificate = base64decode(google_container_cluster.test_cluster.master_auth[0].cluster_ca_certificate)

}

provider "helm" {
  kubernetes = {
    host =  "https://${google_container_cluster.test_cluster.endpoint}"
    token = data.google_client_config.provider.access_token
    cluster_ca_certificate = base64decode(google_container_cluster.test_cluster.master_auth[0].cluster_ca_certificate)
  }
}



# FOR MINIKUBE
# provider "kubernetes" {
#   config_path    = var.kube_config
#   config_context = "minikube"
# }
#
# provider "helm" {
#   kubernetes = {
#     config_path = var.kube_config
#     config_context = "minikube"
#   }
# }
