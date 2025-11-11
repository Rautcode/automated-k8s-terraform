# Applications Module for Kubernetes Cluster

terraform {
  required_version = ">= 1.0"
}

# Input Variables
variable "deploy_sample_apps" {
  description = "Deploy sample microservices applications"
  type        = bool
  default     = true
}

variable "app_replicas" {
  description = "Number of replicas for sample applications"
  type        = number
  default     = 2
}

variable "app_cpu_request" {
  description = "CPU request for sample applications"
  type        = string
  default     = "100m"
}

variable "app_memory_request" {
  description = "Memory request for sample applications"
  type        = string
  default     = "128Mi"
}

variable "enable_ingress_controller" {
  description = "Enable NGINX ingress controller"
  type        = bool
  default     = true
}

variable "enable_monitoring" {
  description = "Enable monitoring stack"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}

# Kubernetes Namespace for Applications
resource "kubernetes_namespace" "applications" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name = "sample-apps"
    
    labels = {
      "app.kubernetes.io/name"       = "sample-apps"
      "app.kubernetes.io/managed-by" = "terraform"
    }
  }
}

# Sample Application 1: Frontend Service
resource "kubernetes_deployment" "frontend" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name      = "frontend"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
    
    labels = {
      app = "frontend"
      tier = "frontend"
    }
  }

  spec {
    replicas = var.app_replicas
    
    selector {
      match_labels = {
        app = "frontend"
        tier = "frontend"
      }
    }

    template {
      metadata {
        labels = {
          app = "frontend"
          tier = "frontend"
        }
      }

      spec {
        container {
          image = "nginx:alpine"
          name  = "frontend"
          
          port {
            container_port = 80
          }
          
          resources {
            requests = {
              cpu    = var.app_cpu_request
              memory = var.app_memory_request
            }
            limits = {
              cpu    = "500m"
              memory = "512Mi"
            }
          }
          
          liveness_probe {
            http_get {
              path = "/"
              port = 80
            }
            initial_delay_seconds = 30
            period_seconds       = 10
          }
          
          readiness_probe {
            http_get {
              path = "/"
              port = 80
            }
            initial_delay_seconds = 5
            period_seconds       = 5
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "frontend" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name      = "frontend"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
    
    labels = {
      app = "frontend"
      tier = "frontend"
    }
  }

  spec {
    selector = {
      app = "frontend"
      tier = "frontend"
    }
    
    port {
      port        = 80
      target_port = 80
    }
    
    type = "ClusterIP"
  }
}

# Sample Application 2: Backend API Service
resource "kubernetes_deployment" "backend" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name      = "backend"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
    
    labels = {
      app = "backend"
      tier = "backend"
    }
  }

  spec {
    replicas = var.app_replicas
    
    selector {
      match_labels = {
        app = "backend"
        tier = "backend"
      }
    }

    template {
      metadata {
        labels = {
          app = "backend"
          tier = "backend"
        }
      }

      spec {
        container {
          image = "hashicorp/http-echo"
          name  = "backend"
          
          args = [
            "-text", "Hello from backend API!"
          ]
          
          port {
            container_port = 5678
          }
          
          resources {
            requests = {
              cpu    = var.app_cpu_request
              memory = var.app_memory_request
            }
            limits = {
              cpu    = "500m"
              memory = "512Mi"
            }
          }
          
          liveness_probe {
            http_get {
              path = "/"
              port = 5678
            }
            initial_delay_seconds = 30
            period_seconds       = 10
          }
          
          readiness_probe {
            http_get {
              path = "/"
              port = 5678
            }
            initial_delay_seconds = 5
            period_seconds       = 5
          }
        }
      }
    }
  }
}

resource "kubernetes_service" "backend" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name      = "backend"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
    
    labels = {
      app = "backend"
      tier = "backend"
    }
  }

  spec {
    selector = {
      app = "backend"
      tier = "backend"
    }
    
    port {
      port        = 80
      target_port = 5678
    }
    
    type = "ClusterIP"
  }
}

# Ingress Configuration
resource "kubernetes_ingress_v1" "frontend_ingress" {
  count = var.deploy_sample_apps && var.enable_ingress_controller ? 1 : 0

  metadata {
    name      = "frontend-ingress"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
    
    annotations = {
      "kubernetes.io/ingress.class" = "nginx"
      "nginx.ingress.kubernetes.io/rewrite-target" = "/"
    }
  }

  spec {
    rule {
      host = "frontend.local"
      
      http {
        path {
          path = "/"
          
          backend {
            service {
              name = kubernetes_service.frontend[0].metadata[0].name
              port {
                number = 80
              }
            }
          }
        }
      }
    }
  }
}

# Helm Release for NGINX Ingress Controller
resource "helm_release" "nginx_ingress" {
  count = var.enable_ingress_controller ? 1 : 0

  name       = "nginx-ingress"
  repository = "https://kubernetes.github.io/ingress-nginx"
  chart      = "ingress-nginx"
  namespace  = "ingress-nginx"
  
  create_namespace = true

  set {
    name  = "controller.service.type"
    value = "LoadBalancer"
  }

  set {
    name  = "controller.service.annotations.service\\.beta\\.kubernetes\\.io/aws-load-balancer-type"
    value = "nlb"
  }

  set {
    name  = "controller.metrics.enabled"
    value = "true"
  }

  set {
    name  = "controller.podAnnotations.prometheus\\.io/scrape"
    value = "true"
  }

  set {
    name  = "controller.podAnnotations.prometheus\\.io/port"
    value = "10254"
  }
}

# Helm Release for Prometheus (Monitoring)
resource "helm_release" "prometheus" {
  count = var.enable_monitoring ? 1 : 0

  name       = "prometheus"
  repository = "https://prometheus-community.github.io/helm-charts"
  chart      = "kube-prometheus-stack"
  namespace  = "monitoring"
  
  create_namespace = true

  set {
    name  = "grafana.enabled"
    value = "true"
  }

  set {
    name  = "prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues"
    value = "false"
  }

  set {
    name  = "grafana.service.type"
    value = "LoadBalancer"
  }

  set {
    name  = "grafana.adminPassword"
    value = "admin123"
  }
}

# ConfigMap for application configuration
resource "kubernetes_config_map" "app_config" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name      = "app-config"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
  }

  data = {
    "config.json" = jsonencode({
      api_url      = "http://backend:80"
      environment  = "production"
      version      = "1.0.0"
    })
  }
}

# Secret for application credentials
resource "kubernetes_secret" "app_secrets" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name      = "app-secrets"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
  }

  data = {
    "database-password" = base64encode("super-secret-password")
    "api-key"          = base64encode("sample-api-key-12345")
  }

  type = "Opaque"
}

# Horizontal Pod Autoscaler for Frontend
resource "kubernetes_horizontal_pod_autoscaler_v2" "frontend_hpa" {
  count = var.deploy_sample_apps ? 1 : 0

  metadata {
    name      = "frontend-hpa"
    namespace = kubernetes_namespace.applications[0].metadata[0].name
  }

  spec {
    scale_target_ref {
      api_version = "apps/v1"
      kind        = "Deployment"
      name        = kubernetes_deployment.frontend[0].metadata[0].name
    }

    min_replicas = 2
    max_replicas = 10

    metric {
      type = "Resource"
      resource {
        name = "cpu"
        target {
          type               = "Utilization"
          average_utilization = 70
        }
      }
    }

    metric {
      type = "Resource"
      resource {
        name = "memory"
        target {
          type               = "Utilization"
          average_utilization = 80
        }
      }
    }
  }
}