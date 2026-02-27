#!/bin/bash
set -e

exec > /var/log/setup-qemu.log 2>&1
echo "Iniciando configuracao da VM Emulada..."

export DEBIAN_FRONTEND=noninteractive
apt-get update
apt-get install -y qemu-system-x86 curl cloud-image-utils

WORK_DIR="/home/ubuntu/qemu"
mkdir -p $WORK_DIR
cd $WORK_DIR

# Ubuntu 22.04 Minimal Cloud Image
IMG_URL="https://cloud-images.ubuntu.com/minimal/releases/jammy/release/ubuntu-22.04-minimal-cloudimg-amd64.img"
DISK_NAME="ubuntu-minimal.img"

if [ ! -f "$DISK_NAME" ]; then
    echo "Baixando imagem do Ubuntu Minimal..."
    curl -L -o $DISK_NAME $IMG_URL
    qemu-img resize $DISK_NAME 5G
fi

SEED_ISO="seed.iso"
cat <<EOF > user-data
#cloud-config
users:
  - name: ubuntu
    passwd: ubuntu
    groups: sudo
    shell: /bin/bash
    sudo: ['ALL=(ALL) NOPASSWD:ALL']
ssh_pwauth: True
chpasswd:
  list: |
     ubuntu:ubuntu
  expire: False
EOF

cloud-localds $SEED_ISO user-data

cat <<EOF > $WORK_DIR/start-vm.sh
#!/bin/bash
exec /usr/bin/qemu-system-x86_64 \\
  -name nested-vm \\
  -m 4096 \\
  -smp 2 \\
  -drive file=$WORK_DIR/$DISK_NAME,format=qcow2,if=virtio \\
  -drive file=$WORK_DIR/$SEED_ISO,format=raw,media=cdrom \\
  -boot c \\
  -accel tcg,thread=multi \\
  -daemonize \\
  -device virtio-rng-pci \\
  -display none \\
  -netdev user,id=net0,hostfwd=tcp::2222-:22 \\
  -device virtio-net-pci,netdev=net0
EOF

chmod +x $WORK_DIR/start-vm.sh

echo "Setup concluido. Para iniciar a VM, execute: $WORK_DIR/start-vm.sh"
