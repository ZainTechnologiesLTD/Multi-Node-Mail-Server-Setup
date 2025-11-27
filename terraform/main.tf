terraform {
  required_version = ">= 1.0"
  required_providers {
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "kubernetes" {
  config_path    = "~/.kube/config"
  config_context = "default"
}

provider "docker" {
  host = "unix:///var/run/docker.sock"
}

# Create namespace for Carbonio
resource "kubernetes_namespace" "carbonio" {
  metadata {
    name = var.kubernetes_namespace
    labels = {
      name    = "carbonio"
      version = var.carbonio_version
    }
  }
}

# Create ConfigMap for configuration
resource "kubernetes_config_map" "carbonio_config" {
  metadata {
    name      = "carbonio-config"
    namespace = kubernetes_namespace.carbonio.metadata[0].name
  }

  data = {
    DOMAIN_NAME           = var.domain_name
    LOCAL_IP              = var.local_ip
    PUBLIC_IP             = var.public_ip
    CARBONIO_VERSION      = var.carbonio_version
    PROMETHEUS_ENABLED    = var.enable_prometheus
    PROMETHEUS_PORT       = var.prometheus_port
    ANSIBLE_USER          = var.ansible_user
    CLUSTER_NAME          = "carbonio-cluster"
    ENVIRONMENT           = "production"
    TIMEZONE              = "UTC"
    UBUNTU_VERSION        = "24.04"
  }
}

# Create ConfigMap for Prometheus configuration
resource "kubernetes_config_map" "prometheus_config" {
  count     = var.enable_prometheus ? 1 : 0
  metadata {
    name      = "prometheus-config"
    namespace = kubernetes_namespace.carbonio.metadata[0].name
  }

  data = {
    "prometheus.yml" = file("${path.module}/../prometheus/prometheus.yml")
  }
}

# Storage Class for persistent volumes
resource "kubernetes_storage_class" "carbonio_storage" {
  metadata {
    name = "carbonio-storage"
  }
  storage_provisioner = "kubernetes.io/host-path"
  reclaim_policy      = "Retain"
  
  parameters = {
    type = "pd-standard"
  }
}

# Output configuration
output "namespace_name" {
  value       = kubernetes_namespace.carbonio.metadata[0].name
  description = "Kubernetes namespace for Carbonio"
}

output "domain_name" {
  value       = var.domain_name
  description = "Carbonio domain name"
}

output "cluster_ips" {
  value = {
    local_ip  = var.local_ip
    public_ip = var.public_ip
  }
  description = "Cluster network information"
}
