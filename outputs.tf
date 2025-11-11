# Cluster Information
output "cluster_name" {
  description = "Name of the Kubernetes cluster"
  value       = module.kubernetes_cluster.cluster_name
}

output "cluster_endpoint" {
  description = "Endpoint for EKS control plane"
  value       = module.kubernetes_cluster.kubernetes_host
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Base64 encoded cluster CA certificate"
  value       = module.kubernetes_cluster.kubernetes_cluster_ca_certificate
  sensitive   = true
}

output "cluster_security_group_id" {
  description = "Security group ID attached to the EKS cluster"
  value       = module.kubernetes_cluster.cluster_security_group_id
}

# Node Group Information
output "node_group_arn" {
  description = "ARN of the EKS Node Group"
  value       = module.kubernetes_cluster.node_group_arn
}

output "node_group_status" {
  description = "Status of the EKS Node Group"
  value       = module.kubernetes_cluster.node_group_status
}

# VPC Information
output "vpc_id" {
  description = "ID of the VPC"
  value       = var.create_vpc ? module.vpc[0].vpc_id : var.existing_vpc_id
}

output "public_subnet_ids" {
  description = "IDs of the public subnets"
  value       = var.create_vpc ? module.vpc[0].public_subnet_ids : []
}

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = var.create_vpc ? module.vpc[0].private_subnet_ids : []
}

# IAM Information
output "cluster_iam_role_arn" {
  description = "IAM role ARN of the EKS cluster"
  value       = module.kubernetes_cluster.cluster_iam_role_arn
}

output "node_group_iam_role_arn" {
  description = "IAM role ARN of the EKS node group"
  value       = module.kubernetes_cluster.node_group_iam_role_arn
}

# Application Information
output "sample_app_urls" {
  description = "URLs of deployed sample applications"
  value       = module.applications.sample_app_urls
}

output "monitoring_dashboard_url" {
  description = "URL of the monitoring dashboard"
  value       = module.applications.monitoring_dashboard_url
}

# Configuration Commands
output "kubectl_config_command" {
  description = "Command to update kubeconfig for the cluster"
  value       = var.cloud_provider == "aws" ? "aws eks update-kubeconfig --region ${var.aws_region} --name ${var.cluster_name}" : var.cloud_provider == "azure" ? "az aks get-credentials --resource-group ${var.cluster_name}-rg --name ${var.cluster_name}" : "gcloud container clusters get-credentials ${var.cluster_name} --zone ${var.gcp_region}-a"
}

output "helm_setup_command" {
  description = "Command to install Helm on the cluster"
  value       = "helm repo add stable https://charts.helm.sh/stable && helm repo update"
}

# Cloud Provider Specific Outputs
output "cloud_provider_outputs" {
  description = "Cloud provider specific cluster outputs"
  value = {
    aws = var.cloud_provider == "aws" ? {
      cluster_arn             = module.kubernetes_cluster.cluster_arn
      cluster_oidc_issuer_url = module.kubernetes_cluster.cluster_oidc_issuer_url
    } : null

    azure = var.cloud_provider == "azure" ? {
      cluster_id          = module.kubernetes_cluster.cluster_id
      node_resource_group = module.kubernetes_cluster.node_resource_group
    } : null

    gcp = var.cloud_provider == "gcp" ? {
      cluster_id       = module.kubernetes_cluster.cluster_id
      cluster_location = module.kubernetes_cluster.cluster_location
    } : null
  }
}

# Resource Information
output "resource_group_name" {
  description = "Name of the resource group (Azure) or equivalent"
  value       = var.cloud_provider == "azure" ? "${var.cluster_name}-rg" : ""
}

# Connection Information for CI/CD
output "cluster_connection_info" {
  description = "Cluster connection information for CI/CD systems"
  value = {
    cluster_endpoint       = module.kubernetes_cluster.kubernetes_host
    cluster_ca_certificate = module.kubernetes_cluster.kubernetes_cluster_ca_certificate
    cluster_name           = var.cluster_name
    region                 = var.cloud_provider == "aws" ? var.aws_region : var.cloud_provider == "azure" ? var.azure_region : var.gcp_region
  }
  sensitive = true
}