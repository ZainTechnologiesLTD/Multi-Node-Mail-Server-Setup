output "cluster_name" {
  value       = "carbonio-cluster"
  description = "Name of the Carbonio cluster"
}

output "domain_name" {
  value       = var.domain_name
  description = "Carbonio cluster domain name"
}

output "namespace_name" {
  value       = kubernetes_namespace.carbonio.metadata[0].name
  description = "Kubernetes namespace for Carbonio"
}

output "cluster_ips" {
  value = {
    local_ip  = var.local_ip
    public_ip = var.public_ip
  }
  description = "Cluster IP addresses"
}

output "carbonio_version" {
  value       = var.carbonio_version
  description = "Carbonio CE version deployed"
}

output "node_count" {
  value       = var.node_count
  description = "Number of nodes in cluster"
}

output "postgres_version" {
  value       = 18
  description = "PostgreSQL version deployed"
}

output "kubernetes_version" {
  value       = "1.28+"
  description = "Kubernetes version"
}

output "storage_class_name" {
  value       = kubernetes_storage_class.carbonio_storage.metadata[0].name
  description = "Storage class for persistent volumes"
}

output "node_endpoints" {
  value = {
    core_node     = "192.168.128.193"
    mta_node      = "192.168.128.194"
    proxy_node    = "192.168.128.195"
    mailstore_node = "192.168.128.196"
    collab_node   = "192.168.128.197"
    docs_node     = "192.168.128.198"
    video_node    = "192.168.128.199"
  }
  description = "Node IP endpoints"
}

output "services" {
  value = {
    prometheus = "http://192.168.128.193:9090"
    grafana    = "http://192.168.128.101:3000"
    webmail    = "https://mail.zangomediclinic.com"
  }
  description = "Service access endpoints"
}

output "credentials" {
  value = {
    admin_user   = "admin"
    domain       = var.domain_name
    mail_domain  = "mail.zangomediclinic.com"
  }
  sensitive   = false
  description = "Default credential information"
}

output "resource_limits" {
  value = {
    memory_limit = var.memory_limit
    cpu_limit    = var.cpu_limit
    storage_size = var.storage_size
  }
  description = "Resource limits per pod"
}

output "network_configuration" {
  value = {
    subnet_cidr = var.subnet_cidr
    pod_cidr    = var.pod_cidr
    dns_domain  = "cluster.local"
  }
  description = "Network configuration"
}

output "deployment_info" {
  value = {
    timestamp   = timestamp()
    environment = "production"
    region      = "local"
  }
  description = "Deployment information"
}
