# Carbonio CE 25.9.0 - 7-Node Full Standard Deployment Guide

## Quick Reference

- **Domain**: mail.zangomediclinic.com
- **Local IP**: 192.168.128.193 (host)
- **Public IP**: 154.66.107.61
- **OS**: Ubuntu 24.04.3
- **Carbonio Version**: 25.9.0
- **PostgreSQL**: 18 (latest)
- **Storage**: 500 GB
- **RAM**: 19 GB total
- **Nodes**: 7

---

## Prerequisites

### System Requirements

- Ubuntu 24.04.3 Server (already installed with 500GB disk, 19GB RAM)
- Root or sudo access
- Stable internet connection

### Required Software

Install all required tools before deployment:

```bash
# Update system
sudo apt-get update && sudo apt-get upgrade -y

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

# Install kubectl (optional, for Kubernetes)
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# Install git
sudo apt-get install -y git

# Verify installations
docker --version
docker-compose --version
ansible --version
terraform --version
kubectl version --client 2>/dev/null || echo "kubectl not installed"
```

---

## Installation Steps

### Step 1: Clone Repository

```bash
cd /home/mehedi
git clone https://github.com/yourusername/carbonio-kubernetes-terraform.git
cd carbonio-kubernetes-terraform
```

### Step 2: Review Configuration

All configuration is already set with your domain and IPs:

- **docker/docker-compose.yml** - Docker container configuration
- **ansible/inventory/carbonio-inventory** - Ansible hosts
- **terraform/terraform.tfvars** - Terraform variables
- **prometheus/prometheus.yml** - Prometheus monitoring

Key IPs already configured:
- Node 1 (Core): 192.168.128.193
- Node 2 (MTA): 192.168.128.194
- Node 3 (Proxy): 192.168.128.195
- Node 4 (Mailstore): 192.168.128.196
- Node 5 (Collab): 192.168.128.197
- Node 6 (Docs): 192.168.128.198
- Node 7 (Video): 192.168.128.199

### Step 3: Deploy Docker Containers

```bash
cd docker
docker-compose up -d

# Wait for containers to start
sleep 30

# Check status
docker-compose ps

# View logs
docker-compose logs -f mail-core
```

### Step 4: Wait for Nodes to Initialize

```bash
# Monitor node startup
docker-compose logs -f

# Test SSH connectivity (wait until successful)
ssh -o StrictHostKeyChecking=no root@192.168.128.193 "hostname"
```

### Step 5: Configure SSH Keys (Optional but Recommended)

```bash
# Generate SSH key if not exists
ssh-keygen -t rsa -N "" -f ~/.ssh/id_rsa

# Copy key to all nodes
for ip in 192.168.128.193 192.168.128.194 192.168.128.195 192.168.128.196 192.168.128.197 192.168.128.198 192.168.128.199; do
    ssh-copy-id -o StrictHostKeyChecking=no root@$ip 2>/dev/null || true
done
```

### Step 6: Deploy Carbonio with Ansible

```bash
cd ../ansible

# Install Carbonio playbook from Galaxy
ansible-galaxy collection install zxbot.carbonio_install --force

# Test connectivity to all nodes
ansible all -u root -i inventory/carbonio-inventory -m ping

# Deploy Carbonio (this takes time, 30-60 minutes depending on network speed)
ansible-playbook site.yml -u root -i inventory/carbonio-inventory -v

# Deploy just the core node first (recommended)
ansible-playbook site.yml -u root -i inventory/carbonio-inventory --limit postgresServers,masterDirectoryServers,serviceDiscoverServers -v
```

### Step 7: Monitor Deployment

```bash
# Check Docker logs
docker-compose -f docker/docker-compose.yml logs -f

# Check Carbonio status on core node
ssh root@192.168.128.193 "zmprov gs $(hostname)"

# Check Prometheus
firefox http://localhost:9090 &

# Check Grafana
firefox http://localhost:3000 &
```

### Step 8: Verify Installation

```bash
# Run health check script
./scripts/health-check.sh

# Check all nodes
ansible all -u root -i ansible/inventory/carbonio-inventory -m command -a "hostname"

# Check Carbonio version
ssh root@192.168.128.193 "zmprov --version"
```

---

## Accessing Services

### Web Interfaces

```
Carbonio Webmail: https://mail.zangomediclinic.com
Prometheus:       http://localhost:9090
Grafana:          http://localhost:3000
  - Username:     admin
  - Password:     admin123!
```

### SSH Access to Nodes

```bash
# Core Node
ssh root@192.168.128.193

# MTA Node
ssh root@192.168.128.194

# Proxy Node
ssh root@192.168.128.195

# Mailstore Node
ssh root@192.168.128.196

# Collaboration Node
ssh root@192.168.128.197

# Documents Node
ssh root@192.168.128.198

# Video Node
ssh root@192.168.128.199
```

### Command Line Administration

```bash
# On core node, administer users
zmprov ca user@zangomediclinic.com password

# List accounts
zmprov gaa

# Set account password
zmprov sp user@zangomediclinic.com newpassword

# Get server info
zmprov gs $(hostname)
```

---

## Kubernetes Deployment (Optional)

If you want to use Kubernetes instead of Docker Compose:

```bash
# Initialize Terraform
cd terraform
terraform init

# Plan deployment
terraform plan -out=tfplan

# Apply configuration
terraform apply tfplan

# Check Kubernetes
kubectl get pods -n carbonio
kubectl get services -n carbonio

# Access services
kubectl port-forward -n carbonio svc/prometheus-service 9090:9090
kubectl port-forward -n carbonio svc/grafana-service 3000:3000
```

---

## Useful Commands

### Docker

```bash
# View all containers
docker-compose -f docker/docker-compose.yml ps

# View specific container logs
docker-compose -f docker/docker-compose.yml logs mail-core

# Execute command in container
docker-compose -f docker/docker-compose.yml exec mail-core bash

# Stop all services
docker-compose -f docker/docker-compose.yml down

# Restart services
docker-compose -f docker/docker-compose.yml restart

# Restart specific service
docker-compose -f docker/docker-compose.yml restart mail-core

# Remove all containers (WARNING: deletes data)
docker-compose -f docker/docker-compose.yml down -v
```

### Ansible

```bash
# Test connectivity
ansible all -u root -i ansible/inventory/carbonio-inventory -m ping

# Gather facts
ansible all -u root -i ansible/inventory/carbonio-inventory -m setup

# Run ad-hoc command
ansible mail-core -u root -i ansible/inventory/carbonio-inventory -m command -a "df -h"

# Rerun specific playbook
ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory --tags=carbonio-core
```

### Prometheus

```bash
# Query Prometheus API
curl http://localhost:9090/api/v1/query?query=up

# Query instant value
curl 'http://localhost:9090/api/v1/query' --data-urlencode 'query=node_memory_MemFree_bytes{instance="192.168.128.193:9100"}'

# Query range
curl 'http://localhost:9090/api/v1/query_range' --data-urlencode 'query=up' --data-urlencode 'start=2025-11-27T00:00:00Z' --data-urlencode 'end=2025-11-28T00:00:00Z' --data-urlencode 'step=1h'
```

---

## Monitoring and Alerts

### Prometheus Scrape Targets

All 7 nodes are automatically configured in Prometheus:
- mail-core:9090, 9100
- mail-mta:9091, 9100
- mail-proxy:9092, 9100
- mail-mailstore:9093, 9100
- mail-collab:9094, 9100
- mail-docs:9095, 9100
- mail-video:9096, 9100

### Alert Rules

Alerts are configured for:
- CPU > 80%
- Memory > 85%
- Disk > 85%
- Node Down
- Service Down
- High System Load
- Network Issues

Access alerts at: http://localhost:9090/alerts

### Grafana Dashboards

Pre-configured dashboards available:
1. **System Overview** - CPU, Memory, Disk
2. **Node Exporter** - Detailed system metrics
3. **PostgreSQL** - Database performance
4. **Docker Stats** - Container metrics
5. **Carbonio Cluster** - Application metrics

---

## Troubleshooting

### Containers Won't Start

```bash
# Check system resources
free -h
df -h

# View detailed logs
docker-compose logs

# Try recreating containers
docker-compose down
docker-compose up -d
```

### SSH Connection Refused

```bash
# Wait longer for containers to initialize
sleep 60

# Check if container is running
docker ps | grep mail-

# Check SSH logs
docker-compose logs mail-core | grep sshd
```

### Ansible Playbook Fails

```bash
# Check Python availability on nodes
ansible all -u root -i ansible/inventory/carbonio-inventory -m command -a "python3 --version"

# Run with verbose output
ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory -vvv

# Check specific group
ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory --limit postgresServers -v
```

### Prometheus Not Scraping Targets

```bash
# Check target status
curl http://localhost:9090/api/v1/targets

# Check if node exporter is running on container
docker exec mail-core curl http://localhost:9100/metrics | head -20

# Verify network connectivity from Prometheus
docker exec mail-prometheus curl http://192.168.128.193:9100/metrics | head -20
```

### PostgreSQL Issues

```bash
# Check if PostgreSQL is running
docker exec mail-core pg_isready

# Check PostgreSQL logs
docker exec mail-core tail -f /var/log/postgresql/postgresql.log

# Connect to database
docker exec -it mail-core psql -U postgres -d postgres

# Check database size
docker exec mail-core psql -U postgres -d postgres -c "SELECT pg_database.datname, pg_size_pretty(pg_database_size(pg_database.datname)) FROM pg_database;"
```

### Carbonio Service Down

```bash
# Check Carbonio status
ssh root@192.168.128.193 "systemctl status carbonio"

# View Carbonio logs
ssh root@192.168.128.193 "tail -f /var/log/carbonio/carbonio.log"

# Restart Carbonio
ssh root@192.168.128.193 "systemctl restart carbonio"

# Check Carbonio mesh status
ssh root@192.168.128.193 "zmprov gs $(hostname)"
```

---

## Backup and Restore

### Backup Configuration

```bash
# Backup Docker volumes
docker run --rm -v mail-core-data:/data -v $(pwd):/backup alpine tar czf /backup/carbonio-backup-$(date +%Y%m%d).tar.gz /data

# Backup PostgreSQL
docker exec mail-core pg_dump -U postgres -d carbonio > carbonio-db-backup-$(date +%Y%m%d).sql
```

### Restore from Backup

```bash
# Restore Docker volumes
docker run --rm -v mail-core-data:/data -v $(pwd):/backup alpine tar xzf /backup/carbonio-backup-*.tar.gz

# Restore PostgreSQL
docker exec -i mail-core psql -U postgres -d carbonio < carbonio-db-backup-*.sql
```

---

## Performance Tuning

### Docker Resource Limits

Edit `docker/docker-compose.yml`:

```yaml
services:
  mail-core:
    deploy:
      resources:
        limits:
          cpus: '2'
          memory: 4G
        reservations:
          cpus: '1'
          memory: 2G
```

### PostgreSQL Tuning

On Node 1 (Core), adjust PostgreSQL parameters:

```bash
ssh root@192.168.128.193

# Edit PostgreSQL config
sudo nano /var/lib/postgresql/18/main/postgresql.conf

# Parameters to tune:
# shared_buffers = 512MB (for 19GB RAM)
# effective_cache_size = 4GB
# work_mem = 50MB
# maintenance_work_mem = 128MB
# checkpoint_completion_target = 0.9

# Restart PostgreSQL
sudo systemctl restart postgresql
```

---

## Next Steps

1. **Configure Domain**: Set up DNS records for mail.zangomediclinic.com
2. **SSL Certificates**: Install valid SSL certificates
3. **User Management**: Create user accounts via web interface or CLI
4. **Backup Strategy**: Set up regular backups
5. **Monitoring**: Configure alert notifications (email, Slack, etc.)
6. **Performance Tuning**: Based on monitoring data, adjust resources

---

## Support and Documentation

- **Official Docs**: https://docs.zextras.com/carbonio/
- **Community Forum**: https://forum.zextras.com/
- **GitHub**: https://github.com/yourusername/carbonio-kubernetes-terraform
- **Issues**: Report problems on GitHub

---

**Last Updated**: November 2025  
**Maintained by**: Your Organization
