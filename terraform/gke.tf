


resource "google_container_cluster" "test_cluster" {
  name     = "terraform-test-cluster"
  location = var.region
  network = google_compute_network.vpc_network.name
  initial_node_count = 1

  deletion_protection = false

  node_config {
    machine_type = "e2-medium"
    preemptible  = true
    disk_size_gb = 30
  }
}




