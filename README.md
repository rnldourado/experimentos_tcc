# TCC — Experimentos com Confidential VMs, SPIRE e Envoy Proxy

Repositório com os artefatos de infraestrutura e benchmarks do TCC. O ambiente é provisionado no **Google Cloud Platform (GCP)** com **Terraform** e consiste em três VMs + um cenário on-premise local com QEMU.

---

## Arquitetura

```mermaid
graph LR
    subgraph GCP["GCP – us-central1-a"]
        subgraph SPIRE["SPIRE Server<br/><i>e2-medium</i>"]
            SS[SPIRE Server]
        end

        subgraph CVM["Confidential VM<br/><i>n2d-standard-4 / AMD Milan / SEV-SNP</i>"]
            SA1[SPIRE Agent]
            EP1["Envoy Proxy<br/>(mTLS listener :10000)"]
            QEMU["QEMU<br/>(VM aninhada)<br/>(app :8881)"]
            EP1 <--"mTLS redirect (10000-:8881)"--> QEMU
        end

        subgraph CLIENT["Client VM<br/><i>e2-medium</i>"]
            SA2[SPIRE Agent]
            EP2["Envoy Proxy<br/>(mTLS egress :8881)"]
            APP["App Cliente<br/>(porta 8881)"]
            EP2 --"mTLS redirect (8881-:10000)"--> APP
        end
    end

    SA1 <-. "Atestação de nó" .-> SS
    SA2 <-. "Atestação de nó" .-> SS
    EP2 -- "mTLS" --> EP1
    SA1 -. "Atestação de workload" .-> EP1
    SA2 -. "Atestação de workload" .-> EP2
```

**Fluxo mTLS:** Client VM → Envoy (egress mTLS, porta 8881) → CVM Envoy (ingress mTLS, porta 10000) → App na VM aninhada (porta 8881).

Identidades SPIFFE:
- CVM: `spiffe://ufcg.edu.br/cvm/envoy`
- Client: `spiffe://ufcg.edu.br/client/envoy`
- Trust Domain: `spiffe://ufcg.edu.br`

---

## Pré-requisitos

- [Terraform](https://developer.hashicorp.com/terraform/install) ≥ 1.0
- [gcloud CLI](https://cloud.google.com/sdk/docs/install) autenticado
- Projeto GCP com as APIs **Compute Engine** habilitadas
- QEMU e `cloud-image-utils` (para o cenário on-premise)
- `sysbench` e `fio` (para os benchmarks)

---

## Estrutura do Repositório

```
├── cloud/gcp/
│   ├── spire-server/    # VM do SPIRE Server
│   ├── cvm/             # Confidential VM (SEV-SNP) + Envoy + QEMU
│   │   └── benchmarks/  # Resultados e análises (CPU/Disco)
│   └── client/          # VM cliente com Envoy
├── on-premise/
│   ├── run-vm.sh        # Cria VM local com QEMU/KVM
│   └── benchmarks/      # Resultados e análises locais
├── scripts/
│   ├── cpu_benchmark.sh # Benchmark de CPU (sysbench)
│   └── disk_benchmark.sh# Benchmark de disco (fio)
└── imagens/
```

---

## Provisionamento do Ambiente (Cloud)

A infraestrutura é criada em **3 etapas sequenciais**. Cada módulo Terraform é independente.

### 1. Configurar credenciais GCP

```bash
gcloud auth application-default login
gcloud config set project <SEU_PROJECT_ID>
```

### 2. Editar variáveis

Em cada diretório (`spire-server/`, `cvm/`, `client/`), edite o arquivo `terraform.tfvars`:

```hcl
project_id = "seu-project-id"
region     = "us-central1"
zone       = "us-central1-a"
```

### 3. Criar o SPIRE Server

```bash
cd cloud/gcp/spire-server
terraform init
terraform plan
terraform apply
```

Outputs:
- `instance_name` — nome da VM
- `instance_external_ip` — IP público do SPIRE Server

> **Pós-provisionamento:** acesse a VM e configure o SPIRE Server manualmente (instalar binários, criar configurações de trust domain `ufcg.edu.br`, registrar workloads).

### 4. Criar a Confidential VM (CVM)

```bash
cd cloud/gcp/cvm
terraform init
terraform plan
terraform apply
```

Outputs:
- `instance_name` — nome da VM
- `instance_external_ip` — IP público da CVM

O startup script (`provision.sh.tpl`) automaticamente:
1. Copia os scripts `setup-qemu.sh` e `envoy-install.sh` para a VM
2. Copia a configuração `envoy-spire.yaml` (Envoy com mTLS via SPIRE SDS)
3. Baixa e extrai o SPIRE Agent v1.14.1

**Pós-provisionamento na CVM:**

```bash
# SSH na VM
gcloud compute ssh confidential-vm-n2d-sev-snp --zone=us-central1-a

# Configurar a VM aninhada via QEMU
cd ~/qemu
bash setup-qemu.sh
bash start-vm.sh        # Inicia a VM aninhada (porta SSH 2222)

# Instalar Envoy
cd ~/envoy
bash envoy-install.sh

# Iniciar Envoy com configuração SPIRE
envoy -c ~/envoy/envoy-spire.yaml
```

### 5. Criar a Client VM

```bash
cd cloud/gcp/client
terraform init
terraform plan
terraform apply
```

Outputs:
- `client_vm_name` — nome da VM
- `client_vm_public_ip` — IP público

O startup script automaticamente instala o **Envoy** e baixa o **SPIRE Agent**.

**Pós-provisionamento no Client:**

```bash
gcloud compute ssh client-vm-envoy --zone=us-central1-a

# Atualizar o IP da CVM no envoy-client.yaml (campo address do cluster cvm_server)
# Iniciar o SPIRE Agent apontando para o SPIRE Server
# Iniciar o Envoy
envoy -c ~/envoy/envoy-client.yaml
```

> **Importante:** o `envoy-client.yaml` contém um IP hardcoded da CVM. Atualize o campo `address` no cluster `cvm_server` com o IP real da CVM obtido no passo 4.

---

## Cenário On-Premise (Local)

Cria uma VM local via QEMU/KVM para benchmarks comparativos:

```bash
cd on-premise
bash run-vm.sh
```

Isso irá:
1. Instalar dependências (QEMU, cloud-utils) se necessário
2. Baixar a imagem Ubuntu 22.04 Minimal Cloud
3. Criar uma VM com 4GB RAM, 2 vCPUs, acesso SSH pela porta 2222

```bash
# Acessar a VM local
ssh -p 2222 ubuntu@localhost   # senha: ubuntu
```

---

## Benchmarks

### CPU (sysbench)

```bash
# Copiar o script para a VM alvo
scp scripts/cpu_benchmark.sh <user>@<host>:~/

# Dentro da VM
sudo apt install -y sysbench
bash cpu_benchmark.sh
```

Parâmetros: 2 threads, 60s por iteração, 30 iterações, prime limit 20000.

Gera um CSV com: `iteration, events_per_second, total_time, total_events`.

### Disco (fio)

```bash
scp scripts/disk_benchmark.sh <user>@<host>:~/

# Dentro da VM
sudo apt install -y fio bc
bash disk_benchmark.sh
```

Testes executados: leitura sequencial, escrita sequencial, leitura aleatória, escrita aleatória.
Cada teste: 30 iterações, 60s por iteração, arquivo de 5GB.

Gera um CSV com: `test, iteration, iops, bandwidth_MBps, latency_ms`.

### Análise dos Resultados

Os notebooks Jupyter em `cloud/gcp/cvm/benchmarks/` e `on-premise/benchmarks/` contêm as análises comparativas dos resultados de CPU e disco entre os diferentes ambientes (CVM, VM aninhada, host).

---

## Destruir o Ambiente

Para evitar custos, destrua os recursos na **ordem inversa**:

```bash
cd cloud/gcp/client      && terraform destroy
cd cloud/gcp/cvm         && terraform destroy
cd cloud/gcp/spire-server && terraform destroy
```

---

## Resumo dos Componentes

| Componente | Tipo de VM | Função |
|---|---|---|
| SPIRE Server | `e2-medium` | Gerencia identidades SPIFFE e trust domain |
| CVM | `n2d-standard-4` (SEV-SNP) | Confidential VM com Envoy mTLS + VM aninhada (QEMU) |
| Client | `e2-medium` | Envia requisições via Envoy mTLS para a CVM |
| On-premise VM | QEMU/KVM local | Baseline para benchmarks comparativos |
