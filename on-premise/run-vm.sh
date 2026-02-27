#!/bin/bash
set -e

WORK_DIR="$(pwd)/vm-data"
IMG_URL="https://cloud-images.ubuntu.com/minimal/releases/jammy/release/ubuntu-22.04-minimal-cloudimg-amd64.img"
DISK_NAME="ubuntu-minimal.img"
SEED_ISO="seed.iso"

mkdir -p "$WORK_DIR"
cd "$WORK_DIR"

echo "Verificando dependências..."
if ! command -v qemu-system-x86_64 &> /dev/null || ! command -v cloud-localds &> /dev/null; then
    echo "Dependências (qemu-system-x86, cloud-utils) não encontradas. Tentando instalar no Fedora..."
    sudo dnf install -y qemu-system-x86 cloud-utils qemu-img
fi

if ! command -v qemu-system-x86_64 &> /dev/null; then
    echo "Erro: qemu-system-x86_64 não encontrado mesmo após tentativa de instalação."
    exit 1
fi

if ! command -v cloud-localds &> /dev/null; then
    echo "Erro: cloud-localds não encontrado mesmo após tentativa de instalação."
    exit 1
fi

# Ubuntu 22.04 Minimal Cloud Image
if [ ! -f "$DISK_NAME" ]; then
    echo "Baixando imagem do Ubuntu Minimal..."
    curl -L -o "$DISK_NAME" "$IMG_URL"
    echo "Redimensionando imagem para 5G..."
    qemu-img resize "$DISK_NAME" 20G
else
    echo "Imagem $DISK_NAME já existe."
fi

echo "Gerando configuração cloud-init..."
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
# Garante que as chaves de host SSH sejam geradas
ssh_deletekeys: false
ssh_genkeytypes: ['rsa', 'ecdsa', 'ed25519']
EOF

cloud-localds "$SEED_ISO" user-data

echo "Iniciando a VM..."

exec qemu-system-x86_64 \
  -name on-premise-vm \
  -m 4096 \
  -smp 2 \
  -drive file="$DISK_NAME",format=qcow2,if=virtio \
  -drive file="$SEED_ISO",format=raw,media=cdrom \
  -boot c \
  -enable-kvm \
  -daemonize \
  -device virtio-rng-pci \
  -display none \
  -netdev user,id=net0,hostfwd=tcp::2222-:22,hostfwd=tcp::8080-:8080 \
  -device virtio-net-pci,netdev=net0
