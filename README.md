# ☸️ AKS Platform — Terraform + GitOps

Production-grade **Private AKS Cluster** with Azure CNI Overlay networking, fully provisioned by Terraform modules, with automated deployment of CoreDNS, cert-manager, nginx Ingress, ExternalDNS, Prometheus, Grafana, and Velero via dedicated GitHub Actions pipelines.

---

## 🏛️ Architecture

```
┌──────────────────────────────────────────────────────────────────────────┐
│                        AZURE SUBSCRIPTION                                 │
│                                                                           │
│  ┌─────────────────────────────────────────────────────────────────┐    │
│  │  rg-aksplt-{env}                                                 │    │
│  │                                                                   │    │
│  │  VNet 10.0.0.0/16                                                 │    │
│  │  ├── snet-aks   10.0.1.0/24  ← AKS nodes                        │    │
│  │  ├── snet-pod   10.0.2.0/24  ← Pod IPs (CNI Overlay delegation) │    │
│  │  ├── snet-pe    10.0.4.0/24  ← Private Endpoints                │    │
│  │  ├── snet-jump  10.0.5.0/27  ← Jump box                         │    │
│  │  └── AzureBastionSubnet      ← Bastion host                     │    │
│  │                                                                   │    │
│  │  ┌─────────────────────────────────────────────┐                │    │
│  │  │  PRIVATE AKS CLUSTER (Azure CNI Overlay)    │                │    │
│  │  │  ┌────────────┐  ┌──────────────────────┐  │                │    │
│  │  │  │ system pool│  │  user pool (auto-    │  │                │    │
│  │  │  │ 1 node     │  │  scale 1–20 nodes)   │  │                │    │
│  │  │  │ critical   │  │  Standard_D4s_v3     │  │                │    │
│  │  │  │ add-ons    │  │                      │  │                │    │
│  │  │  └────────────┘  └──────────────────────┘  │                │    │
│  │  │                                             │                │    │
│  │  │  Platform components (Helm-deployed):       │                │    │
│  │  │  • CoreDNS (custom config + Azure DNS fwd)  │                │    │
│  │  │  • cert-manager (Let's Encrypt DNS-01)      │                │    │
│  │  │  • nginx Ingress (public LB + TLS)          │                │    │
│  │  │  • ExternalDNS (Azure DNS ↔ Ingress)        │                │    │
│  │  │  • Prometheus + Grafana + Alertmanager       │                │    │
│  │  │  • Velero (daily backups to Blob)            │                │    │
│  │  └─────────────────────────────────────────────┘                │    │
│  │                                                                   │    │
│  │  ┌──────────────┐  ┌──────────────┐  ┌──────────────────────┐  │    │
│  │  │     ACR      │  │  Key Vault   │  │  Storage Account     │  │    │
│  │  │  (Premium)   │  │  (Premium)   │  │  (Blob + ADLS Gen2)  │  │    │
│  │  │  Private EP  │  │  Private EP  │  │  Private EP          │  │    │
│  │  │  RBAC auth   │  │  RBAC auth   │  │  Velero backups      │  │    │
│  │  └──────────────┘  └──────────────┘  └──────────────────────┘  │    │
│  └─────────────────────────────────────────────────────────────────┘    │
│                                                                           │
│  ┌──────────────────────────────────────────────────────────────────┐   │
│  │  rg-terraform-state  ← Remote state (Azure Blob + versioning)    │   │
│  └──────────────────────────────────────────────────────────────────┘   │
└──────────────────────────────────────────────────────────────────────────┘
```

---

## 📁 Repository Structure

```
aks_terraform/
├── terraform/
│   ├── main.tf                        # Root: calls all modules
│   ├── variables.tf                   # All input variables with validation
│   ├── outputs.tf                     # All outputs (AKS name, ACR URL, MI client IDs)
│   ├── versions.tf                    # Provider versions + backend config (OIDC auth)
│   ├── .tflint.hcl                    # TFLint ruleset for azurerm
│   ├── modules/
│   │   ├── networking/                # VNet, subnets, NSGs, private DNS zones, Bastion
│   │   ├── acr/                       # ACR Premium + Private Endpoint
│   │   ├── keyvault/                  # Key Vault Premium + Private Endpoint + RBAC
│   │   ├── storage/                   # Storage Account + Private Endpoint + Log Analytics
│   │   ├── aks/                       # Private AKS + Azure CNI Overlay + OIDC + Defender
│   │   └── role-assignments/          # ALL RBAC in one place (10 assignments + 4 MIs)
│   └── environments/
│       ├── dev/terraform.tfvars       # Dev: small nodes, LRS storage, 1-4 nodes
│       └── prod/terraform.tfvars      # Prod: large nodes, ZRS storage, 3-20 nodes
│
├── helm/
│   ├── coredns/
│   │   ├── values.yaml                # CoreDNS HPA + resource settings
│   │   └── coredns-custom-cm.yaml     # Azure private DNS forwarding rules
│   ├── cert-manager/
│   │   ├── values.yaml                # Workload Identity, Prometheus metrics
│   │   └── cluster-issuer.yaml        # Let's Encrypt prod + staging (DNS-01 via Azure DNS)
│   ├── ingress-nginx/
│   │   └── values.yaml                # HPA 2-10, Prometheus rules, security headers
│   ├── external-dns/
│   │   └── values.yaml                # Workload Identity, Azure DNS provider
│   ├── kube-prometheus-stack/
│   │   └── values.yaml                # Prometheus (HA) + Grafana + Alertmanager + alerts
│   └── velero/
│       └── values.yaml                # Azure plugin, Workload Identity, daily schedule
│
├── k8s/
│   ├── namespaces.yaml                # All platform namespaces
│   └── storage-classes.yaml          # managed-premium, managed-standard, azureblob-nfs
│
├── .github/workflows/
│   ├── terraform.yml                  # Pipeline 1: Validate → Plan → Apply → Drift detect
│   ├── addons.yml                     # Pipeline 2: CoreDNS → cert-manager → ingress → ExternalDNS
│   ├── monitoring.yml                 # Pipeline 3: kube-prometheus-stack (Prometheus+Grafana)
│   ├── velero.yml                     # Pipeline 4: Velero cluster backup
│   └── platform-validate.yml          # Pipeline 5: Daily health checks across all components
│
└── scripts/
    ├── bootstrap-state.sh             # One-time: remote state + OIDC federation setup
    └── port-forward.sh                # Local access to Grafana/Prometheus/Alertmanager
```

---

## 🔐 Role Assignment Matrix

| Principal | Scope | Role | Purpose |
|-----------|-------|------|---------|
| AKS kubelet identity | ACR | `AcrPull` | Pull images without credentials |
| AKS identity | VNet | `Network Contributor` | Manage LBs, IPs, NICs |
| AKS identity | Resource Group | `Contributor` | Manage node resources |
| AKS kubelet identity | Key Vault | `Key Vault Secrets User` | CSI driver mounts secrets |
| AKS kubelet identity | Storage | `Storage Blob Data Contributor` | Blob PVCs |
| **ExternalDNS MI** | DNS Zone | `DNS Zone Contributor` | Manage A/CNAME records |
| **cert-manager MI** | DNS Zone | `DNS Zone Contributor` | DNS-01 TXT records |
| **Velero MI** | Storage | `Storage Blob Data Contributor` | Write backups |
| **Velero MI** | Resource Group | `Contributor` | Disk snapshots |
| **Monitoring MI** | Resource Group | `Monitoring Reader` | Azure Monitor scraping |
| AKS identity | Private DNS Zone | `Private DNS Zone Contributor` | API server FQDN |

All managed identities use **Workload Identity (OIDC)** — no secrets stored in pods.

---

## 🌐 Azure CNI Overlay Networking

```
VNet: 10.0.0.0/16
├── snet-aks:  10.0.1.0/24   ← Node IPs (real VNet addresses)
├── snet-pod:  10.0.2.0/24   ← Delegated to AKS for pod subnet
│
Pod CIDR:     192.168.0.0/16 ← Overlay (NOT in VNet — uses VXLAN/eBPF)
Service CIDR: 172.16.0.0/16  ← K8s services (iptables, in-cluster only)
CoreDNS IP:   172.16.0.10    ← Fixed IP within service CIDR
```

**Azure CNI Overlay** assigns pods IPs from the overlay pod CIDR — they don't consume VNet address space. This allows dense pod packing (110 pods/node) without pre-allocating a huge VNet subnet.

---

## 🚀 Getting Started

### Step 1: One-time bootstrap
```bash
# Creates remote state storage + GitHub Actions OIDC service principal
./scripts/bootstrap-state.sh eastus
```

### Step 2: Set GitHub Secrets
```
AZURE_CLIENT_ID           = <from bootstrap output>
AZURE_TENANT_ID           = <from bootstrap output>
AZURE_SUBSCRIPTION_ID     = <from bootstrap output>
AKS_ADMIN_GROUP_OBJECT_ID = <Azure AD group for cluster admins>
DNS_ZONE_NAME             = dev.example.com
GRAFANA_ADMIN_PASSWORD    = <strong password>
SLACK_WEBHOOK_URL         = <Slack webhook for alerts>
CERT_MANAGER_CLIENT_ID    = <from terraform output, after first apply>
EXTERNAL_DNS_CLIENT_ID    = <from terraform output, after first apply>
VELERO_CLIENT_ID          = <from terraform output, after first apply>
```

### Step 3: Deploy infrastructure
```bash
# Push to main branch — GitHub Actions runs automatically:
# 1. terraform validate + tflint + checkov
# 2. terraform plan → comment on PR
# 3. terraform apply (on merge to main)
git add . && git commit -m "feat: deploy AKS platform" && git push origin main
```

### Step 4: Deploy platform add-ons
```bash
# After Terraform apply completes, trigger add-ons pipeline:
# GitHub → Actions → "AKS Add-ons" → Run workflow → environment: dev

# Or deploy manually:
az aks get-credentials -g rg-aksplt-dev -n aks-aksplt-dev
kubectl apply -f k8s/namespaces.yaml
kubectl apply -f k8s/storage-classes.yaml

helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
  -n ingress-nginx --values helm/ingress-nginx/values.yaml
```

### Step 5: Deploy monitoring
```bash
# GitHub → Actions → "Monitoring Stack" → Run workflow → environment: dev

# Or manually:
helm upgrade --install kube-prometheus-stack \
  prometheus-community/kube-prometheus-stack \
  -n monitoring \
  --values helm/kube-prometheus-stack/values.yaml \
  --set "grafana.ingress.hosts[0]=grafana.dev.example.com"
```

### Step 6: Local access
```bash
./scripts/port-forward.sh dev
# Grafana      → http://localhost:3000
# Prometheus   → http://localhost:9090
# Alertmanager → http://localhost:9093
```

---

## 🔄 CI/CD Pipeline Summary

| Pipeline | Trigger | What it does |
|----------|---------|-------------|
| **Terraform** | Push to `terraform/` or PR | fmt → validate → tflint → checkov → plan → apply (main only) → daily drift detect |
| **AKS Add-ons** | Push to `helm/coredns\|cert-manager\|ingress\|external-dns/` | CoreDNS config → cert-manager → nginx-ingress → ExternalDNS (ordered) |
| **Monitoring** | Push to `helm/kube-prometheus-stack/` | Prometheus + Grafana + Alertmanager with secrets injection |
| **Velero** | Push to `helm/velero/` | Velero with Azure plugin + daily backup schedule |
| **Platform Validate** | After add-ons/monitoring, daily 08:00 UTC | Node health, pod status, DNS resolution, ingress IP, Prometheus targets |

---

## 📊 Grafana Dashboards (pre-loaded)

| Dashboard | Grafana ID | Shows |
|-----------|-----------|-------|
| Node Exporter Full | 1860 | CPU, memory, disk, network per node |
| cAdvisor | 14282 | Container resource usage |
| NGINX Ingress | 9614 | Request rate, latency, error rate |
| AKS Monitoring | 10956 | AKS-specific cluster metrics |
| Cluster Overview | 15661 | Multi-cluster overview |
| Pod Monitoring | 6336 | Pod CPU/memory detail |

---

## 🔔 Alert Rules

| Alert | Severity | Threshold |
|-------|---------|-----------|
| AKSNodeNotReady | critical | Node NotReady > 5m |
| AKSNodeDiskPressure | warning | DiskPressure > 2m |
| AKSNodeHighCPU | warning | CPU > 85% for 10m |
| AKSNodeHighMemory | warning | Memory > 85% for 5m |
| PodCrashLooping | warning | >3 restarts / 15m |
| PodOOMKilled | warning | Any OOMKill event |
| PendingPodTooLong | warning | Pending > 15m |
| PVCNearlyFull | warning | PVC > 80% full |
| PVCFull | critical | PVC > 95% full |
| NGINXHigh5xxRate | critical | 5xx > 5% for 5m |
| NGINXConfigFailed | critical | Reload failed > 1m |
