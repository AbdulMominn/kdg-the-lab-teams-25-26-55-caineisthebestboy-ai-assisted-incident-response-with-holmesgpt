output "instance_public_ip" {
  value       = ""                                          # The actual value to be outputted
  description = "The public IP address of the EC2 instance" # Description of what this output represents
}
output "gke_cluster_endpoint" {
  value       = google_container_cluster.test_cluster.endpoint
  description = "The endpoint of the GKE cluster"
}


