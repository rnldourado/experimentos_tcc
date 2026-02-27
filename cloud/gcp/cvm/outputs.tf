output "instance_name" {
  description = "Name of the created instance"
  value       = google_compute_instance.confidential_vm.name
}

output "instance_external_ip" {
  description = "External IP of the created instance"
  value       = google_compute_instance.confidential_vm.network_interface[0].access_config[0].nat_ip
}
