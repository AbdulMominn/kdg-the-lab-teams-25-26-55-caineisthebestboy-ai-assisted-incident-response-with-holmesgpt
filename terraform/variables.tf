
############################
# VARIABLES (for flexibility)
############################

variable "testing_namespace_v1" {
  description = "The name of the Kubernetes namespace"
  type        = string
  default     = "testing-apps"
}
variable "monitoring_namespace_v1" {
  description = "The name of the Kubernetes namespace"
  type        = string
  default     = "monitoring"
}
variable "holmesgpt_namespace_v1" {
  description = "The name of the HolmesGPT namespace"
  type        = string
  default     = "holmesgpt"
}

variable "gemini_secret_name" {
  description = "Name of Gemini API key secret in GSM"
  type        = string
  default     = "openai-api-key"
}


variable "test_yaml_path" {
  description = "The path of the folder containing all the testing apps' YAMLs"
  type        = string
  default     = "../kubernetes/namespaces/test-apps"
}


variable "monitoring_yaml_path" {
  description = "The path of the folder containing YAMLs for configuring the monitoring stack"
  type        = string
  default     = "../kubernetes/namespaces/monitoring"
}
variable "holmes_yaml_path" {
  description = "The path of the folder containing YAMLs for configuring the holmesGPT"
  type        = string
  default     = "../kubernetes/namespaces/holmesgpt"
}

variable "region" {
  description = "The region of the GCP project"
  type        = string
  default     = "europe-west1"
}
variable "zone" {
  description = "The zone of the GCP project"
  type        = string
  default     = "europe-west1-b"
}

variable "project_id" {
  description = "PROJECT ID OF OUR CLOUD PROJECT"
  type        = string
  default     = "holmesgpt"
}


variable "kube_config" {
  type    = string
  default = "~/.kube/config"
}