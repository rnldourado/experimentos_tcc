#!/bin/bash
set -e

mkdir -p /home/tccranieldourado_gmail_com/qemu
mkdir -p /home/tccranieldourado_gmail_com/envoy

cat <<'EndSetupQemu' > /home/tccranieldourado_gmail_com/qemu/setup-qemu.sh
${setup_qemu_content}
EndSetupQemu
chmod +x /home/tccranieldourado_gmail_com/qemu/setup-qemu.sh

cat <<'EndEnvoyInstall' > /home/tccranieldourado_gmail_com/envoy/envoy-install.sh
${envoy_install_content}
EndEnvoyInstall
chmod +x /home/tccranieldourado_gmail_com/envoy/envoy-install.sh

cat <<'EndEnvoyYaml' > /home/tccranieldourado_gmail_com/envoy/envoy-spire.yaml
${envoy_spire_content}
EndEnvoyYaml

cd /home/tccranieldourado_gmail_com
echo "Downloading Spire 1.14.1..."
curl -L -O https://github.com/spiffe/spire/releases/download/v1.14.1/spire-1.14.1-linux-amd64-musl.tar.gz
tar xzvf spire-1.14.1-linux-amd64-musl.tar.gz

chown -R tccranieldourado_gmail_com:tccranieldourado_gmail_com /home/tccranieldourado_gmail_com
