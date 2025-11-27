# Quick Start Guide

## Project Setup Complete! ✅

Your Carbonio CE 25.9.0 infrastructure is ready for deployment.

### Current Configuration

- **Domain**: mail.zangomediclinic.com
- **Local IP**: 192.168.128.193 (host machine)
- **Public IP**: 154.66.107.61
- **Carbonio Version**: 25.9.0
- **PostgreSQL**: Version 18 (latest)
- **Ubuntu**: 24.04.3
- **Nodes**: 7 (Full Standard scenario)
- **Storage**: 500 GB
- **RAM**: 19 GB

### GitHub Repository

Your project is ready to be pushed to GitHub:

```bash
# Add remote repository (replace with your GitHub repo URL)
git remote add origin https://github.com/MehediHossain95/carbonio-kubernetes-terraform.git

# Push to GitHub
git branch -M main
git push -u origin main
```

---

## 🚀 Quick Deployment Steps

### 1. Install Prerequisites (if not already installed)

```bash
# Update system
sudo apt-get update && sudo apt-get upgrade -y

# Install all required tools
sudo apt-get install -y \
    curl wget git openssh-server openssh-client \
    python3 python3-pip jq

# Install Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sudo sh get-docker.sh
sudo usermod -aG docker $USER
newgrp docker

# Install Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose

# Install Ansible
sudo apt-get install -y ansible

# Install Terraform
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo apt-key add -
sudo apt-add-repository "deb [arch=amd64] https://apt.releases.hashicorp.com $(lsb_release -cs) main"
sudo apt-get update && sudo apt-get install -y terraform

# Verify installations
docker --version
docker-compose --version
ansible --version
terraform --version
```

### 2. Navigate to Project

```bash
cd /home/mehedi/carbonio-kubernetes-terraform
```

### 3. Deploy Docker Containers (7 Nodes)

```bash
cd docker

# Start all 7 Docker containers (core, mta, proxy, mailstore, collab, docs, video)
docker-compose up -d

# Monitor startup (wait 1-2 minutes for nodes to initialize)
docker-compose ps

# View detailed logs
docker-compose logs -f mail-core
```

### 4. Verify Node Connectivity

```bash
# Test SSH to each node
for ip in 192.168.128.193 192.168.128.194 192.168.128.195 192.168.128.196 192.168.128.197 192.168.128.198 192.168.128.199; do
    echo "Testing $ip..."
    ssh -o ConnectTimeout=2 -o StrictHostKeyChecking=no root@$ip "hostname" && echo "✓ Connected" || echo "✗ Failed"
done
```

### 5. Deploy Carbonio with Ansible

```bash
cd ../ansible

# Install Carbonio playbook from Ansible Galaxy
ansible-galaxy collection install zxbot.carbonio_install --force

# Test connectivity to all nodes
ansible all -u root -i inventory/carbonio-inventory -m ping

# Deploy Carbonio (IMPORTANT: This takes 30-60 minutes)
ansible-playbook site.yml -u root -i inventory/carbonio-inventory -v

# To deploy just the core node first (recommended):
ansible-playbook site.yml -u root -i inventory/carbonio-inventory \
    --limit postgresServers,masterDirectoryServers,serviceDiscoverServers -v
```

### 6. Monitor Deployment

```bash
# Run health check script
cd ../scripts
./health-check.sh

# View real-time logs
cd ../docker
docker-compose logs -f

# Check Prometheus
firefox http://localhost:9090 &

# Check Grafana
firefox http://localhost:3000 &
```

---

## 📊 Node Configuration Summary

| Node | IP | Components | Ports |
|------|----|-----------|----|
| **1 - Core** | 192.168.128.193 | Mesh, Directory, PostgreSQL 18, Monitoring, Syslog | 22, 80, 443, 389, 636, 5432, 9090 |
| **2 - MTA** | 192.168.128.194 | Mail Transfer Agent, ClamAV, SpamAssassin | 22, 25, 110, 143, 465, 587, 993, 995 |
| **3 - Proxy** | 192.168.128.195 | Reverse Proxy, Nginx, Webmail | 22, 80, 443, 3128 |
| **4 - Mailstore** | 192.168.128.196 | Mailstore, Provisioning, Tasks | 22, 7070, 143 |
| **5 - Collab** | 192.168.128.197 | Files, Chats, WorkStream | 22, 443, 8080 |
| **6 - Docs** | 192.168.128.198 | Docs, Editor, Preview | 22, 443, 8081 |
| **7 - Video** | 192.168.128.199 | Video Server, Recording | 22, 443, 8082, 8888 |
| **Prometheus** | 192.168.128.100 | Monitoring, Metrics | 9090 |
| **Grafana** | 192.168.128.101 | Dashboards, Visualization | 3000 |

---

## 🔐 Credentials

- **SSH Username**: root
- **SSH Password**: carbonio (change immediately after deployment)
- **Webmail URL**: https://mail.zangomediclinic.com
- **Grafana URL**: http://localhost:3000
  - Username: admin
  - Password: admin123! (change after first login)
- **Prometheus URL**: http://localhost:9090

---

## 📁 Project Structure

```
carbonio-kubernetes-terraform/
├── README.md                          # Project overview
├── INSTALLATION_GUIDE.md              # Detailed installation guide
├── LICENSE                            # MIT License
├── .gitignore                        # Git ignore patterns
│
├── docker/                           # Docker Compose setup
│   └── docker-compose.yml            # 7-node Docker configuration
│
├── kubernetes/                       # Kubernetes manifests
│   ├── namespace.yaml                # Carbonio namespace
│   ├── services.yaml                 # Service definitions
│   └── (additional K8s files)
│
├── terraform/                        # Infrastructure as Code
│   ├── main.tf                       # Main configuration
│   ├── variables.tf                  # Input variables
│   ├── outputs.tf                    # Output values
│   ├── provider.tf                   # Provider config
│   └── terraform.tfvars              # Environment variables
│
├── ansible/                          # Configuration management
│   ├── ansible.cfg                   # Ansible configuration
│   ├── inventory/
│   │   └── carbonio-inventory        # Hosts file (7 nodes)
│   └── (roles and playbooks)
│
├── prometheus/                       # Monitoring setup
│   ├── prometheus.yml                # Prometheus config (scrape jobs)
│   └── alert_rules.yml               # Alert rules
│
└── scripts/                          # Utility scripts
    ├── deploy.sh                     # Deployment orchestration
    └── health-check.sh               # Health check script
```

---

## 🔧 Useful Commands

### Docker Commands

```bash
# View all running containers
docker-compose -f docker/docker-compose.yml ps

# View logs from specific node
docker-compose -f docker/docker-compose.yml logs mail-core

# Execute command in container
docker-compose -f docker/docker-compose.yml exec mail-core bash

# Restart specific service
docker-compose -f docker/docker-compose.yml restart mail-core

# Stop all services
docker-compose -f docker/docker-compose.yml down

# Remove all (WARNING: deletes data)
docker-compose -f docker/docker-compose.yml down -v
```

### Ansible Commands

```bash
# Test connectivity
ansible all -u root -i ansible/inventory/carbonio-inventory -m ping

# Run command on specific nodes
ansible mail-core -u root -i ansible/inventory/carbonio-inventory -m command -a "df -h"

# Run playbook with verbose output
ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory -vvv

# Limit to specific hosts
ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory --limit mtaServers
```

### SSH Access

```bash
# SSH to nodes
ssh root@192.168.128.193  # Core node
ssh root@192.168.128.194  # MTA node
ssh root@192.168.128.195  # Proxy node
# ... and so on for other nodes
```

### Monitoring

```bash
# Check Prometheus targets
curl http://localhost:9090/api/v1/targets | jq '.data.activeTargets'

# Query metrics
curl 'http://localhost:9090/api/v1/query?query=up'

# View Prometheus targets health
firefox http://localhost:9090/targets
```

---

## 📋 Deployment Checklist

- [ ] Install all prerequisites (Docker, Ansible, Terraform)
- [ ] Review docker-compose.yml configuration
- [ ] Start Docker containers: `docker-compose up -d`
- [ ] Wait for containers to initialize (2-3 minutes)
- [ ] Test SSH connectivity to all nodes
- [ ] Install Carbonio playbook: `ansible-galaxy collection install zxbot.carbonio_install`
- [ ] Run Ansible playbook: `ansible-playbook site.yml ...`
- [ ] Monitor deployment progress
- [ ] Verify all services are running
- [ ] Access Webmail: https://mail.zangomediclinic.com
- [ ] Create first user account
- [ ] Configure DNS records
- [ ] Install SSL certificates
- [ ] Set up backups
- [ ] Configure monitoring alerts

---

## 🆘 Troubleshooting

### Containers won't start
```bash
# Check system resources
free -h && df -h

# View detailed logs
docker-compose logs --tail=100

# Try recreating
docker-compose down && docker-compose up -d
```

### SSH connection refused
```bash
# Wait longer for containers to boot
sleep 60

# Check if container is running
docker ps | grep mail-

# Check SSH in logs
docker-compose logs mail-core | grep sshd
```

### Ansible playbook fails
```bash
# Check Python on nodes
ansible all -u root -i ansible/inventory/carbonio-inventory -m command -a "python3 --version"

# Run with verbose debugging
ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory -vvv

# Check specific group
ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory --limit postgresServers -v
```

---

## 📚 Documentation Files

- **README.md** - Comprehensive project overview
- **INSTALLATION_GUIDE.md** - Step-by-step installation instructions
- **docker/docker-compose.yml** - Docker container definitions (well commented)
- **ansible/inventory/carbonio-inventory** - Ansible hosts file with all nodes
- **prometheus/prometheus.yml** - Prometheus scrape configuration
- **prometheus/alert_rules.yml** - Alert rules for monitoring

---

## 🔗 Useful Resources

- **Carbonio Docs**: https://docs.zextras.com/carbonio/
- **Ansible Docs**: https://docs.ansible.com/
- **Terraform Docs**: https://www.terraform.io/docs/
- **Docker Docs**: https://docs.docker.com/
- **Prometheus Docs**: https://prometheus.io/docs/
- **Zextras Forum**: https://forum.zextras.com/

---

## 📞 Support

For issues specific to this deployment:
1. Check INSTALLATION_GUIDE.md Troubleshooting section
2. Review logs: `docker-compose logs`
3. Run health check: `./scripts/health-check.sh`
4. Check Prometheus: http://localhost:9090
5. Review Carbonio docs: https://docs.zextras.com/carbonio/

---

## 📝 Next: Push to GitHub

Once you've tested locally and everything works:

```bash
# Create repository on GitHub (MehediHossain95)
# Then:

cd /home/mehedi/carbonio-kubernetes-terraform

# Add remote
git remote add origin https://github.com/MehediHossain95/carbonio-kubernetes-terraform.git

# Rename branch to main
git branch -M main

# Push to GitHub
git push -u origin main

# View your repository
firefox https://github.com/MehediHossain95/carbonio-kubernetes-terraform
```

---

**Happy Deploying! 🚀**

For questions, refer to the INSTALLATION_GUIDE.md or check Carbonio documentation.

Generated: November 27, 2025
