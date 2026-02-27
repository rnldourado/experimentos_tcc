output "instance_name" {
  value = google_compute_instance.spire_server.name
}

output "instance_external_ip" {
  value = google_compute_instance.spire_server.network_interface[0].access_config[0].nat_ip
}
