# Automated Kubernetes Cluster Provisioning with Terraform

This project provides a comprehensive solution for provisioning managed Kubernetes clusters across multiple cloud providers (AWS EKS, Azure AKS, Google GKE) using Terraform. It includes automated networking, security configurations, and sample microservices deployment.

## Features

- **Multi-Cloud Support**: Deploy Kubernetes clusters on AWS EKS, Azure AKS, or Google GKE
- **Automated Networking**: VPC, subnets, route tables, NAT gateways, and security groups
- **Security**: IAM roles, security groups, network policies, and cluster security configurations
- **Sample Applications**: Deploy microservices using Kubernetes manifests and Helm charts
- **Monitoring**: Integrated Prometheus and Grafana monitoring stack
- **Remote State**: Terraform remote state management with locking using S3 and DynamoDB
- **Scalability**: Configurable node groups with auto-scaling capabilities

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                    Terraform Configuration                       │
├─────────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌──────────────┐  ┌──────────────┐        │
│  │     VPC      │  │  Kubernetes  │  │  Security    │        │
│  │   Module     │  │    Cluster   │  │   Module     │        │
│  │              │  │   Module     │  │              │        │
│  │ - VPC        │  │              │  │ - IAM Roles  │        │
│  │ - Subnets    │  │ - EKS/AKS/GKE│  │ - Security   │        │
│  │ - NAT Gateways│  │ - Node Groups│  │   Groups     │        │
│  │ - Route Tables│  │ - Auto-scaling│  │ - Network    │        │
│  └─────────────┘  └──────────────┘  │   Policies    │        │
│                   │                 └──────────────┘        │
│                   │                                           │
│                   └──────────────────────────────────────────┤
│                                                              │
│  ┌──────────────┐                                          │
│  │ Applications │                                          │
│  │   Module     │                                          │
│  │              │                                          │
│  │ - Sample Apps│                                          │
│  │ - Helm Charts│                                          │
│  │ - Monitoring │                                          │
│  │ - Ingress    │                                          │
│  └──────────────┘                                          │
└──────────────────────────────────────────────────────────────┘
                           │
                           ▼
              ┌─────────────────────────────┐
              │   Managed Kubernetes Cluster │
              │     (EKS / AKS / GKE)       │
              └─────────────────────────────┘
```

## Prerequisites

- Terraform >= 1.0
- AWS CLI configured with appropriate credentials
- Azure CLI (if using Azure)
- Google Cloud SDK (if using GCP)
- kubectl
- helm

## Quick Start

### 1. Clone and Initialize

```bash
git clone <repository-url>
cd Automated-Kubernetes-Cluster-Provisioning-with-Terraform
cp terraform.tfvars.example terraform.tfvars
```

### 2. Configure Your Environment

Edit `terraform.tfvars` with your specific configuration:

```hcl
project_name    = "my-k8s-project"
environment     = "development"
cloud_provider  = "aws"  # or "azure" or "gcp"
cluster_name    = "my-cluster"
aws_region      = "us-west-2"
```

### 3. Set Up Remote State (Optional but Recommended)

First, create the backend resources:

```bash
# Create S3 bucket and DynamoDB table for state management
aws s3 mb s3://your-terraform-state-bucket-name
aws dynamodb create-table \
  --table-name terraform-state-lock \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST

# Update backend.tf with your bucket name
sed -i 's/your-terraform-state-bucket/your-terraform-state-bucket-name/g' backend.tf
```

### 4. Deploy the Infrastructure

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Deploy the infrastructure
terraform apply
```

### 5. Configure kubectl

After deployment, configure kubectl to connect to your cluster:

```bash
# For AWS EKS
aws eks update-kubeconfig --region us-west-2 --name my-cluster

# For Azure AKS
az aks get-credentials --resource-group myResourceGroup --name my-cluster

# For Google GKE
gcloud container clusters get-credentials my-cluster --zone us-central1-a
```

### 6. Verify Deployment

```bash
# Check cluster status
kubectl get nodes

# Check deployed applications
kubectl get pods --all-namespaces

# Check services
kubectl get services --all-namespaces
```

## Configuration

### Cloud Provider Selection

Choose your cloud provider by setting `cloud_provider` in `terraform.tfvars`:

- **AWS**: Set `cloud_provider = "aws"`
- **Azure**: Set `cloud_provider = "azure"`
- **GCP**: Set `cloud_provider = "gcp"`

### Node Groups Configuration

Configure node groups in `terraform.tfvars`:

```hcl
node_group_instance_types = ["t3.medium"]
node_group_desired_size   = 2
node_group_max_size       = 5
node_group_min_size       = 1
```

### Networking Configuration

```hcl
vpc_cidr            = "10.0.0.0/16"
public_subnet_cidrs = ["10.0.1.0/24", "10.0.2.0/24"]
private_subnet_cidrs = ["10.0.3.0/24", "10.0.4.0/24"]
availability_zones  = ["us-west-2a", "us-west-2b"]
```

### Application Deployment

```hcl
deploy_sample_apps        = true
sample_app_replicas       = 3
enable_monitoring         = true
enable_ingress_controller = true
```

## Sample Applications

The project deploys sample microservices including:

- **Frontend Service**: A web application accessible via ingress
- **Backend API**: RESTful API service
- **Database**: PostgreSQL database
- **Monitoring**: Prometheus and Grafana stack

### Accessing Applications

After deployment, you can access the applications:

```bash
# Get the ingress IP
kubectl get ingress -n sample-apps

# Add to /etc/hosts (example)
echo "<INGRESS_IP> frontend.local" | sudo tee -a /etc/hosts

# Access frontend
curl http://frontend.local
```

### Monitoring Dashboard

Access Grafana dashboard:

```bash
# Port forward to Grafana
kubectl port-forward -n monitoring svc/grafana 3000:80

# Access at http://localhost:3000
# Default credentials: admin/admin
```

## Security Features

- **IAM Roles**: Fine-grained permissions for cluster and node groups
- **Security Groups**: Network security for cluster and applications
- **Network Policies**: Kubernetes network policies for pod-to-pod communication
- **Encryption**: TLS encryption for cluster communication
- **Audit Logging**: Cluster audit logs enabled

## Remote State Management

The project uses S3 for state storage and DynamoDB for state locking:

- **S3 Bucket**: Stores Terraform state files with versioning enabled
- **DynamoDB Table**: Provides distributed locking for state operations
- **Encryption**: State files are encrypted at rest

## Troubleshooting

### Common Issues

1. **Provider Authentication Errors**
   - Ensure AWS/Azure/GCP credentials are properly configured
   - Check provider-specific CLI tools are installed and configured

2. **Resource Creation Failures**
   - Check service quotas in your cloud provider
   - Verify region availability for selected instance types

3. **kubectl Connection Issues**
   - Ensure cluster is in "ACTIVE" state before configuring kubectl
   - Check security group rules allow access

4. **Application Deployment Issues**
   - Check pod logs: `kubectl logs -n sample-apps <pod-name>`
   - Verify service endpoints: `kubectl get endpoints -n sample-apps`

### Debugging Commands

```bash
# Check Terraform state
terraform state list

# View Terraform logs
export TF_LOG=DEBUG
terraform apply

# Check cluster events
kubectl get events --all-namespaces

# Check pod status
kubectl describe pod -n sample-apps <pod-name>
```

## Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Warning**: This will delete all resources including persistent data. Make sure to backup any important data before destroying.

## Best Practices

1. **Use Remote State**: Always use remote state for team collaboration
2. **State Locking**: Enable state locking to prevent concurrent modifications
3. **Version Control**: Keep Terraform configurations in version control
4. **Environment Separation**: Use separate state files for different environments
5. **Resource Tagging**: Consistent tagging strategy for cost management
6. **Security**: Follow least privilege principle for IAM roles
7. **Monitoring**: Enable cluster logging and monitoring
8. **Backup**: Regular backup of state files and important data

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
- Check the troubleshooting section
- Review Terraform logs
- Check cloud provider documentation
- Open an issue in the repository