variable "domain_name" {
  description = "Carbonio domain name"
  type        = string
  default     = "mail.zangomediclinic.com"
}

variable "local_ip" {
  description = "Local network IP address"
  type        = string
  default     = "192.168.128.193"
}

variable "public_ip" {
  description = "Public IP address"
  type        = string
  default     = "154.66.107.61"
}

variable "kubernetes_namespace" {
  description = "Kubernetes namespace for Carbonio"
  type        = string
  default     = "carbonio"
}

variable "docker_image" {
  description = "Base Docker image for nodes"
  type        = string
  default     = "ubuntu:24.04"
}

variable "carbonio_version" {
  description = "Carbonio CE version"
  type        = string
  default     = "25.9.0"
}

variable "node_count" {
  description = "Number of nodes in cluster"
  type        = number
  default     = 7
}

variable "storage_size" {
  description = "Storage size for each node"
  type        = string
  default     = "50Gi"
}

variable "memory_limit" {
  description = "Memory limit per pod"
  type        = string
  default     = "2Gi"
}

variable "cpu_limit" {
  description = "CPU limit per pod"
  type        = string
  default     = "1000m"
}

variable "prometheus_port" {
  description = "Prometheus server port"
  type        = number
  default     = 9090
}

variable "enable_prometheus" {
  description = "Enable Prometheus monitoring"
  type        = bool
  default     = true
}

variable "ansible_user" {
  description = "Ansible SSH user"
  type        = string
  default     = "ansible"
}

variable "subnet_cidr" {
  description = "Subnet CIDR for cluster network"
  type        = string
  default     = "10.0.0.0/16"
}

variable "pod_cidr" {
  description = "Pod CIDR for Kubernetes"
  type        = string
  default     = "10.244.0.0/16"
}
