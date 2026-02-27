#!/bin/bash
set -e

mkdir -p /home/tccranieldourado_gmail_com/envoy

cat <<'EOF' > /home/tccranieldourado_gmail_com/envoy/envoy-install.sh
#!/bin/bash
set -e

wget -O- https://apt.envoyproxy.io/signing.key | sudo gpg --dearmor -o /etc/apt/keyrings/envoy-keyring.gpg

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/envoy-keyring.gpg] https://apt.envoyproxy.io jammy main" | sudo tee /etc/apt/sources.list.d/envoy.list

sudo apt-get update
sudo apt-get install -y envoy

echo "Envoy instalado com sucesso!"

# 3. Validar instalação
envoy --version
EOF

chmod +x /home/tccranieldourado_gmail_com/envoy/envoy-install.sh

/home/tccranieldourado_gmail_com/envoy/envoy-install.sh

cd /home/tccranieldourado_gmail_com
echo "Baixando Spire 1.14.1..."
curl -L -O https://github.com/spiffe/spire/releases/download/v1.14.1/spire-1.14.1-linux-amd64-musl.tar.gz
tar xzvf spire-1.14.1-linux-amd64-musl.tar.gz

chown -R tccranieldourado_gmail_com:tccranieldourado_gmail_com /home/tccranieldourado_gmail_com
