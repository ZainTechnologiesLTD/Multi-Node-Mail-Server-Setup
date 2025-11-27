#!/bin/bash

# Health check script for Carbonio cluster
# This script monitors the health of all 7 nodes and services

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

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
}

check_docker_containers() {
    log_info "Checking Docker container status..."
    
    containers=("mail-core" "mail-mta" "mail-proxy" "mail-mailstore" "mail-collab" "mail-docs" "mail-video" "mail-prometheus" "mail-grafana")
    
    for container in "${containers[@]}"; do
        if docker ps | grep -q "$container"; then
            log_success "$container is running"
        else
            log_error "$container is not running"
        fi
    done
}

check_node_connectivity() {
    log_info "Checking node connectivity via SSH..."
    
    nodes=("192.168.128.193:mail-core" "192.168.128.194:mail-mta" "192.168.128.195:mail-proxy" "192.168.128.196:mail-mailstore" "192.168.128.197:mail-collab" "192.168.128.198:mail-docs" "192.168.128.199:mail-video")
    
    for node_info in "${nodes[@]}"; do
        IFS=':' read -r ip hostname <<< "$node_info"
        if ping -c 1 -W 2 "$ip" &> /dev/null; then
            log_success "$hostname ($ip) is reachable"
        else
            log_error "$hostname ($ip) is not reachable"
        fi
    done
}

check_carbonio_services() {
    log_info "Checking Carbonio services status..."
    
    # Check core node
    if ssh -o ConnectTimeout=2 -o StrictHostKeyChecking=no root@192.168.128.193 "systemctl is-active carbonio 2>/dev/null" &> /dev/null; then
        log_success "Carbonio service is running on core node"
    else
        log_warning "Could not verify Carbonio service status on core node"
    fi
}

check_database() {
    log_info "Checking PostgreSQL database..."
    
    if docker exec mail-core pg_isready -h localhost 2>/dev/null | grep -q "accepting connections"; then
        log_success "PostgreSQL is accepting connections"
    else
        log_error "PostgreSQL is not responding"
    fi
}

check_prometheus() {
    log_info "Checking Prometheus metrics..."
    
    if curl -s http://localhost:9090/-/healthy | grep -q "ok"; then
        log_success "Prometheus is healthy"
        
        # Check target status
        log_info "Prometheus targets:"
        curl -s http://localhost:9090/api/v1/targets | jq '.data.activeTargets[] | {job: .labels.job, instance: .labels.instance, health: .health}' 2>/dev/null || log_warning "Could not fetch target status"
    else
        log_error "Prometheus is not responding"
    fi
}

check_grafana() {
    log_info "Checking Grafana..."
    
    if curl -s http://localhost:3000/api/health | grep -q "ok"; then
        log_success "Grafana is healthy"
    else
        log_error "Grafana is not responding"
    fi
}

check_disk_space() {
    log_info "Checking disk space..."
    
    # Check host disk
    available=$(df / | awk 'NR==2 {print $4}')
    total=$(df / | awk 'NR==2 {print $2}')
    used_percent=$((100 - (available * 100 / total)))
    
    log_info "Disk usage: ${used_percent}%"
    
    if [ $used_percent -gt 85 ]; then
        log_error "Disk usage is critically high (${used_percent}%)"
    elif [ $used_percent -gt 70 ]; then
        log_warning "Disk usage is high (${used_percent}%)"
    else
        log_success "Disk usage is normal (${used_percent}%)"
    fi
}

check_memory() {
    log_info "Checking memory usage..."
    
    # Check host memory
    total=$(free | grep Mem | awk '{print $2}')
    used=$(free | grep Mem | awk '{print $3}')
    used_percent=$((used * 100 / total))
    
    log_info "Memory usage: ${used_percent}%"
    
    if [ $used_percent -gt 85 ]; then
        log_error "Memory usage is critically high (${used_percent}%)"
    elif [ $used_percent -gt 70 ]; then
        log_warning "Memory usage is high (${used_percent}%)"
    else
        log_success "Memory usage is normal (${used_percent}%)"
    fi
}

check_network() {
    log_info "Checking network configuration..."
    
    # Check if Docker network exists
    if docker network ls | grep -q "carbonio_network"; then
        log_success "Docker network 'carbonio_network' exists"
    else
        log_error "Docker network 'carbonio_network' not found"
    fi
}

generate_report() {
    echo ""
    log_info "Generating comprehensive health report..."
    
    cat > /tmp/carbonio-health-report.txt << EOF
Carbonio CE 25.9.0 Health Report
Generated: $(date)
Domain: mail.zangomediclinic.com
Local IP: 192.168.128.193
Public IP: 154.66.107.61

EOF

    docker-compose -f docker/docker-compose.yml ps >> /tmp/carbonio-health-report.txt 2>&1
    
    log_success "Health report saved to /tmp/carbonio-health-report.txt"
    cat /tmp/carbonio-health-report.txt
}

main() {
    log_info "Starting Carbonio cluster health check..."
    echo ""
    
    check_docker_containers
    echo ""
    
    check_node_connectivity
    echo ""
    
    check_network
    echo ""
    
    check_disk_space
    echo ""
    
    check_memory
    echo ""
    
    check_prometheus
    echo ""
    
    check_grafana
    echo ""
    
    check_carbonio_services
    echo ""
    
    check_database
    echo ""
    
    generate_report
    
    log_success "Health check completed"
}

main
