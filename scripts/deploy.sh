#!/bin/bash

#########################################################################
# Carbonio CE 25.9.0 - Full Standard 7-Node Deployment
# Installation and Deployment Script
# Domain: mail.zangomediclinic.com
# Local IP: 192.168.128.193
# Public IP: 154.66.107.61
#########################################################################

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

# Check prerequisites
check_prerequisites() {
    log_info "Checking prerequisites..."
    
    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker is not installed. Please install Docker first."
    fi
    log_success "Docker is installed"
    
    # Check Docker Compose
    if ! command -v docker-compose &> /dev/null; then
        log_error "Docker Compose is not installed. Please install Docker Compose first."
    fi
    log_success "Docker Compose is installed"
    
    # Check Ansible
    if ! command -v ansible &> /dev/null; then
        log_error "Ansible is not installed. Please install Ansible first."
    fi
    log_success "Ansible is installed"
    
    # Check Terraform
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform is not installed. Please install Terraform first."
    fi
    log_success "Terraform is installed"
    
    # Check kubectl (if using Kubernetes)
    if ! command -v kubectl &> /dev/null; then
        log_warning "kubectl is not installed. Skipping Kubernetes deployment."
    else
        log_success "kubectl is installed"
    fi
}

# Deploy Docker containers
deploy_docker() {
    log_info "Deploying Docker containers..."
    
    cd ./docker
    
    # Create networks and volumes
    log_info "Creating Docker network and volumes..."
    docker-compose up -d --no-start
    
    # Start containers
    log_info "Starting Docker containers..."
    docker-compose up -d
    
    # Wait for containers to be ready
    log_info "Waiting for containers to be ready..."
    sleep 30
    
    # Check container status
    log_info "Checking container status..."
    docker-compose ps
    
    cd ..
    
    log_success "Docker deployment completed"
}

# Configure SSH on nodes
configure_ssh() {
    log_info "Configuring SSH access to nodes..."
    
    # Wait for SSH to be ready
    sleep 10
    
    # Test SSH connectivity to each node
    nodes=("192.168.128.193" "192.168.128.194" "192.168.128.195" "192.168.128.196" "192.168.128.197" "192.168.128.198" "192.168.128.199")
    
    for node in "${nodes[@]}"; do
        log_info "Testing SSH connection to $node..."
        for i in {1..30}; do
            if ssh -o ConnectTimeout=2 -o StrictHostKeyChecking=no root@$node "echo OK" 2>/dev/null; then
                log_success "SSH connection successful to $node"
                break
            fi
            if [ $i -eq 30 ]; then
                log_error "SSH connection failed to $node after 30 attempts"
            fi
            sleep 2
        done
    done
}

# Deploy Carbonio with Ansible
deploy_ansible() {
    log_info "Deploying Carbonio with Ansible..."
    
    cd ./ansible
    
    # Install Carbonio playbook from Galaxy
    log_info "Installing Carbonio playbook from Ansible Galaxy..."
    ansible-galaxy collection install zxbot.carbonio_install --force
    
    # Run playbook
    log_info "Running Carbonio deployment playbook..."
    ansible-playbook site.yml -u root -i inventory/carbonio-inventory -v
    
    cd ..
    
    log_success "Ansible deployment completed"
}

# Deploy Kubernetes manifests
deploy_kubernetes() {
    log_info "Deploying Kubernetes manifests..."
    
    # Check if kubectl is available
    if ! command -v kubectl &> /dev/null; then
        log_warning "kubectl not found. Skipping Kubernetes deployment."
        return
    fi
    
    # Apply namespace
    log_info "Creating Carbonio namespace..."
    kubectl apply -f kubernetes/namespace.yaml
    
    # Apply services
    log_info "Creating Carbonio services..."
    kubectl apply -f kubernetes/services.yaml
    
    # Wait for services to be ready
    sleep 10
    
    log_success "Kubernetes deployment completed"
}

# Deploy Prometheus monitoring
deploy_prometheus() {
    log_info "Deploying Prometheus monitoring stack..."
    
    # Check if prometheus container is running
    if docker ps | grep -q "mail-prometheus"; then
        log_success "Prometheus is already running"
    else
        log_error "Prometheus container is not running"
    fi
}

# Initialize Terraform
init_terraform() {
    log_info "Initializing Terraform..."
    
    cd ./terraform
    
    terraform init
    
    log_info "Terraform initialized"
    log_info "To plan deployment: terraform plan"
    log_info "To apply deployment: terraform apply"
    
    cd ..
}

# Validate deployment
validate_deployment() {
    log_info "Validating deployment..."
    
    # Check Docker containers
    log_info "Checking Docker containers..."
    docker-compose -f docker/docker-compose.yml ps
    
    # Check services
    log_info "Checking Carbonio services..."
    for node in mail-core mail-mta mail-proxy mail-mailstore mail-collab mail-docs mail-video; do
        if docker ps | grep -q "$node"; then
            log_success "$node is running"
        else
            log_error "$node is not running"
        fi
    done
    
    # Check Prometheus
    if docker ps | grep -q "mail-prometheus"; then
        log_success "Prometheus is running"
        log_info "Access Prometheus at: http://localhost:9090"
    fi
    
    # Check Grafana
    if docker ps | grep -q "mail-grafana"; then
        log_success "Grafana is running"
        log_info "Access Grafana at: http://localhost:3000 (admin/admin123!)"
    fi
    
    log_success "Deployment validation completed"
}

# Display summary
display_summary() {
    cat << EOF

${GREEN}========================================${NC}
${GREEN}Carbonio CE 25.9.0 Deployment Summary${NC}
${GREEN}========================================${NC}

${BLUE}Cluster Information:${NC}
  Domain:        mail.zangomediclinic.com
  Local IP:      192.168.128.193
  Public IP:     154.66.107.61
  Version:       25.9.0
  PostgreSQL:    18

${BLUE}Node Configuration:${NC}
  Node 1 (Core):          192.168.128.193 - Mesh, Directory, PostgreSQL, Monitoring
  Node 2 (MTA):           192.168.128.194 - Mail Transfer Agent, AV/AS
  Node 3 (Proxy):         192.168.128.195 - Reverse Proxy, Webmail
  Node 4 (Mailstore):     192.168.128.196 - Mailstore, Provisioning, Tasks
  Node 5 (Collab):        192.168.128.197 - Files, Chats, WorkStream
  Node 6 (Docs):          192.168.128.198 - Docs, Editor, Preview
  Node 7 (Video):         192.168.128.199 - Video Server, Recording

${BLUE}Access Information:${NC}
  Webmail:       https://mail.zangomediclinic.com
  Prometheus:    http://localhost:9090
  Grafana:       http://localhost:3000
  Admin User:    admin
  Default Pass:  (set during installation)

${BLUE}Next Steps:${NC}
  1. SSH into nodes and complete installation if needed:
     ssh root@192.168.128.193
  
  2. Monitor deployment:
     docker-compose -f docker/docker-compose.yml logs -f
  
  3. Check Prometheus:
     firefox http://localhost:9090
  
  4. Access Grafana dashboards:
     firefox http://localhost:3000
  
  5. For Kubernetes deployment:
     cd terraform
     terraform plan
     terraform apply

${BLUE}Useful Commands:${NC}
  View all containers:     docker-compose -f docker/docker-compose.yml ps
  View container logs:     docker-compose -f docker/docker-compose.yml logs <service>
  Stop all services:       docker-compose -f docker/docker-compose.yml down
  Restart services:        docker-compose -f docker/docker-compose.yml restart

${GREEN}========================================${NC}

EOF
}

# Main deployment flow
main() {
    log_info "Starting Carbonio CE 25.9.0 deployment..."
    log_info "Domain: mail.zangomediclinic.com"
    log_info "Local IP: 192.168.128.193"
    log_info "Public IP: 154.66.107.61"
    
    # Check prerequisites
    check_prerequisites
    
    # Deploy Docker
    log_info "Phase 1: Docker Deployment"
    deploy_docker
    
    # Configure SSH
    log_info "Phase 2: SSH Configuration"
    configure_ssh
    
    # Deploy Prometheus
    log_info "Phase 3: Monitoring Setup"
    deploy_prometheus
    
    # Initialize Terraform
    log_info "Phase 4: Terraform Initialization"
    init_terraform
    
    # Deploy Kubernetes
    log_info "Phase 5: Kubernetes Deployment"
    deploy_kubernetes
    
    # Validate deployment
    log_info "Phase 6: Deployment Validation"
    validate_deployment
    
    # Display summary
    display_summary
    
    log_success "Deployment completed successfully!"
    log_info "For Ansible deployment, run: ansible-playbook ansible/site.yml -u root -i ansible/inventory/carbonio-inventory"
}

# Run main function
main
