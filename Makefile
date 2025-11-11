# Makefile for Automated Kubernetes Cluster Provisioning

.PHONY: help init plan apply destroy clean fmt validate security-check

# Default target
help:
	@echo "Available targets:"
	@echo "  init          - Initialize Terraform"
	@echo "  plan          - Show Terraform plan"
	@echo "  apply         - Apply Terraform configuration"
	@echo "  destroy       - Destroy all resources"
	@echo "  clean         - Clean up temporary files"
	@echo "  fmt           - Format Terraform files"
	@echo "  validate      - Validate Terraform configuration"
	@echo "  security-check - Run security checks"
	@echo "  setup-backend - Set up remote state backend"
	@echo "  kubeconfig    - Configure kubectl"
	@echo "  test-apps     - Test deployed applications"
	@echo "  monitoring    - Access monitoring dashboard"

# Initialize Terraform
init:
	@echo "Initializing Terraform..."
	terraform init

# Show Terraform plan
plan:
	@echo "Generating Terraform plan..."
	terraform plan -out=tfplan

# Apply Terraform configuration
apply:
	@echo "Applying Terraform configuration..."
	terraform apply tfplan

# Destroy all resources
destroy:
	@echo "Destroying all resources..."
	terraform destroy

# Clean up temporary files
clean:
	@echo "Cleaning up temporary files..."
	rm -rf .terraform/
	rm -f terraform.tfplan
	rm -f tfplan
	rm -f *.log

# Format Terraform files
fmt:
	@echo "Formatting Terraform files..."
	terraform fmt -recursive

# Validate Terraform configuration
validate:
	@echo "Validating Terraform configuration..."
	terraform validate

# Run security checks
security-check:
	@echo "Running security checks..."
	@echo "Checking for sensitive data in Terraform files..."
	@grep -r -i "password\|secret\|key\|token" --include="*.tf" . || true
	@echo "Checking for hardcoded credentials..."
	@find . -name "*.tf" -exec grep -l "aws_access_key_id\|aws_secret_access_key" {} \; || true

# Set up remote state backend
setup-backend:
	@echo "Setting up remote state backend..."
	@echo "Creating S3 bucket for state storage..."
	@read -p "Enter S3 bucket name: " bucket; \
	aws s3 mb s3://$$bucket || true
	@echo "Creating DynamoDB table for state locking..."
	aws dynamodb create-table \
		--table-name terraform-state-lock \
		--attribute-definitions AttributeName=LockID,AttributeType=S \
		--key-schema AttributeName=LockID,KeyType=HASH \
		--billing-mode PAY_PER_REQUEST || true
	@echo "Backend setup complete. Update backend.tf with your bucket name."

# Configure kubectl
kubeconfig:
	@echo "Configuring kubectl..."
	@read -p "Enter cluster name: " cluster; \
	read -p "Enter region (default: us-west-2): " region; \
	region=$${region:-us-west-2}; \
	aws eks update-kubeconfig --region $$region --name $$cluster

# Test deployed applications
test-apps:
	@echo "Testing deployed applications..."
	@echo "Checking cluster nodes..."
	kubectl get nodes
	@echo "Checking sample applications..."
	kubectl get pods -n sample-apps
	@echo "Checking services..."
	kubectl get services -n sample-apps
	@echo "Checking ingress..."
	kubectl get ingress -n sample-apps

# Access monitoring dashboard
monitoring:
	@echo "Accessing monitoring dashboard..."
	@echo "Port forwarding to Grafana..."
	kubectl port-forward -n monitoring svc/grafana 3000:80 &
	@echo "Access Grafana at http://localhost:3000"
	@echo "Default credentials: admin/admin"

# Development workflow
dev: init plan
	@echo "Development workflow complete. Review plan and run 'make apply' to deploy."

# Production workflow
prod: init validate security-check plan
	@echo "Production workflow complete. Review plan and run 'make apply' to deploy."

# Backup state
backup-state:
	@echo "Backing up Terraform state..."
	@read -p "Enter backup bucket name: " bucket; \
	aws s3 cp terraform.tfstate s3://$$bucket/terraform-backups/terraform-$$(date +%Y%m%d-%H%M%S).tfstate || true

# Restore state
restore-state:
	@echo "Restoring Terraform state..."
	@read -p "Enter backup file S3 URL: " backup_url; \
	aws s3 cp $$backup_url terraform.tfstate

# Show cluster info
cluster-info:
	@echo "Cluster Information:"
	@echo "===================="
	@terraform output -json | jq -r 'to_entries[] | "\(.key): \(.value.value)"' || terraform output

# Show costs (AWS only)
costs:
	@echo "Estimating costs..."
	@echo "Note: This is a rough estimate. Actual costs may vary."
	@echo "EKS Cluster: ~$0.10/hour"
	@echo "EC2 Instances: ~$0.05-0.20/hour per instance"
	@echo "Load Balancer: ~$0.025/hour"
	@echo "Storage: ~$0.10/GB/month"

# Lint Terraform files
lint:
	@echo "Linting Terraform files..."
	@command -v tflint >/dev/null 2>&1 && tflint --init && tflint || echo "tflint not installed, skipping..."

# Generate documentation
docs:
	@echo "Generating documentation..."
	@command -v terraform-docs >/dev/null 2>&1 && terraform-docs markdown . > TERRAFORM_DOCS.md || echo "terraform-docs not installed, skipping..."

# Check provider versions
check-versions:
	@echo "Checking provider versions..."
	terraform providers

# Lock provider versions
lock-versions:
	@echo "Locking provider versions..."
	terraform providers lock -platform=windows_amd64 -platform=linux_amd64 -platform=darwin_amd64