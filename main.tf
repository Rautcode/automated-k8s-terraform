terraform {
  required_version = ">= 1.0"

  # Use local backend for testing (comment out for production)
  backend "local" {
    path = "terraform.tfstate"
  }
}

# Provider selection based on user preference
variable "cloud_provider" {
  description = "Cloud provider for Kubernetes cluster (aws, azure, gcp)"
  type        = string
  default     = "aws"

  validation {
    condition     = contains(["aws", "azure", "gcp"], var.cloud_provider)
    error_message = "Cloud provider must be one of: aws, azure, gcp."
  }
}

# Kubernetes Provider
provider "kubernetes" {
  host                   = module.kubernetes_cluster.kubernetes_host
  cluster_ca_certificate = base64decode(module.kubernetes_cluster.kubernetes_cluster_ca_certificate)
  token                  = module.kubernetes_cluster.kubernetes_token

  # Fallback for different cloud providers
  dynamic "exec" {
    for_each = var.cloud_provider == "aws" ? [1] : []
    content {
      api_version = "client.authentication.k8s.io/v1beta1"
      command     = "aws"
      args        = ["eks", "get-token", "--cluster-name", module.kubernetes_cluster.cluster_name]
    }
  }
}

# Helm Provider for deploying applications
provider "helm" {
  kubernetes {
    host                   = module.kubernetes_cluster.kubernetes_host
    cluster_ca_certificate = base64decode(module.kubernetes_cluster.kubernetes_cluster_ca_certificate)
    token                  = module.kubernetes_cluster.kubernetes_token
  }
}

# Main module for Kubernetes cluster creation
module "kubernetes_cluster" {
  source = "./modules/kubernetes-cluster"

  cloud_provider = var.cloud_provider
  cluster_name   = var.cluster_name
  environment    = var.environment
  region         = var.cloud_provider == "aws" ? var.aws_region : var.cloud_provider == "azure" ? var.azure_region : var.gcp_region

  # Node group configuration
  node_group_instance_types = var.node_group_instance_types
  node_group_desired_size   = var.node_group_desired_size
  node_group_max_size       = var.node_group_max_size
  node_group_min_size       = var.node_group_min_size

  # Networking configuration
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  # Security configuration
  cluster_version = var.kubernetes_version
  enable_logging  = var.enable_cluster_logging

  # Tags
  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "terraform"
  }
}

# VPC Module for networking
module "vpc" {
  source = "./modules/vpc"

  count = var.create_vpc ? 1 : 0

  name                 = "${var.cluster_name}-vpc"
  cidr                 = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs

  enable_nat_gateway   = true
  single_nat_gateway   = false
  enable_dns_hostnames = true
  enable_dns_support   = true

  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "terraform"
  }
}

# Security groups and IAM roles module
module "security" {
  source = "./modules/security"

  cluster_name = var.cluster_name
  vpc_id       = var.create_vpc ? module.vpc[0].vpc_id : var.existing_vpc_id

  # Cloud-specific security configurations
  cloud_provider = var.cloud_provider

  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "terraform"
  }
}

# Application deployment module
module "applications" {
  source = "./modules/applications"

  depends_on = [module.kubernetes_cluster]

  # Deploy sample microservices
  deploy_sample_apps = var.deploy_sample_applications

  # Application configurations
  app_replicas       = var.app_replicas
  app_cpu_request    = var.app_cpu_request
  app_memory_request = var.app_memory_request

  # Helm chart configurations
  enable_ingress_controller = var.enable_ingress_controller
  enable_monitoring         = var.enable_monitoring

  tags = {
    Environment = var.environment
    Project     = var.project_name
    ManagedBy   = "terraform"
  }
}