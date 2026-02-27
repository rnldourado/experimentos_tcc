provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

resource "google_compute_instance" "confidential_vm" {
  name             = "confidential-vm-n2d-sev-snp"
  machine_type     = "n2d-standard-4" # N2D family supports confidential computing
  zone             = var.zone
  min_cpu_platform = "AMD Milan" # Required for SEV-SNP

  confidential_instance_config {
    enable_confidential_compute = true
    confidential_instance_type  = "SEV_SNP"
  }

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = var.disk_size
    }
  }

  scheduling {
    on_host_maintenance = "TERMINATE"
    automatic_restart   = true
  }

  network_interface {
    network = "default"
    access_config {
      # Ephemeral public IP
    }
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  metadata_startup_script = templatefile("${path.module}/provision.sh.tpl", {
    setup_qemu_content    = file("${path.module}/setup-qemu.sh")
    envoy_install_content = file("${path.module}/envoy-install.sh")
    envoy_spire_content   = file("${path.module}/envoy-spire.yaml")
  })


  tags = ["confidential-vm"]
}
