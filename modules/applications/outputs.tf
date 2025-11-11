# Application Outputs

output "sample_app_urls" {
  description = "URLs of deployed sample applications"
  value = var.deploy_sample_apps ? {
    frontend = "http://frontend.local (add to /etc/hosts)"
    backend  = "http://backend.sample-apps.svc.cluster.local"
  } : {}
}

output "monitoring_dashboard_url" {
  description = "URL of the monitoring dashboard"
  value = var.enable_monitoring ? "http://grafana.monitoring.svc.cluster.local" : "Not enabled"
}

output "application_namespace" {
  description = "Name of the applications namespace"
  value = var.deploy_sample_apps ? (length(kubernetes_namespace.applications) > 0 ? kubernetes_namespace.applications[0].metadata[0].name : "") : ""
}

output "frontend_service_name" {
  description = "Name of the frontend service"
  value = var.deploy_sample_apps ? (length(kubernetes_service.frontend) > 0 ? kubernetes_service.frontend[0].metadata[0].name : "") : ""
}

output "backend_service_name" {
  description = "Name of the backend service"
  value = var.deploy_sample_apps ? (length(kubernetes_service.backend) > 0 ? kubernetes_service.backend[0].metadata[0].name : "") : ""
}

output "ingress_controller_status" {
  description = "Status of NGINX ingress controller"
  value = var.enable_ingress_controller ? (length(helm_release.nginx_ingress) > 0 ? "Deployed" : "Not deployed") : "Not enabled"
}

output "monitoring_stack_status" {
  description = "Status of monitoring stack"
  value = var.enable_monitoring ? (length(helm_release.prometheus) > 0 ? "Deployed" : "Not deployed") : "Not enabled"
}