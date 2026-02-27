output "client_vm_public_ip" {
  description = "Public IP address of the client VM"
  value       = google_compute_instance.client_vm.network_interface[0].access_config[0].nat_ip
}

output "client_vm_name" {
  description = "Name of the client VM"
  value       = google_compute_instance.client_vm.name
}
