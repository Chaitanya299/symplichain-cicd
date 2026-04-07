# All input variables — override with staging.tfvars or prod.tfvars

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name prefix for all resources"
  type        = string
  default     = "symplichain"
}

variable "environment" {
  description = "Deployment environment (staging or prod)"
  type        = string
  validation {
    condition     = contains(["staging", "prod"], var.environment)
    error_message = "Environment must be staging or prod."
  }
}

variable "vpc_id" {
  description = "VPC ID where all resources will be created"
  type        = string
}

variable "private_subnet_id" {
  description = "Private subnet ID for EC2 instances"
  type        = string
}

variable "private_subnet_ids" {
  description = "List of private subnet IDs for RDS and ElastiCache (multi-AZ)"
  type        = list(string)
}

variable "nginx_private_ip" {
  description = "Private IP CIDR of Nginx instance (to restrict gunicorn access)"
  type        = string
}

variable "bastion_cidr" {
  description = "CIDR of bastion host for SSH access"
  type        = string
}

variable "ec2_ami_id" {
  description = "Ubuntu 22.04 LTS AMI ID"
  type        = string
}

variable "ec2_instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.medium"
}

variable "ec2_key_name" {
  description = "EC2 key pair name for SSH"
  type        = string
}

variable "rds_instance_class" {
  description = "RDS instance class"
  type        = string
  default     = "db.t3.micro"
}

variable "db_username" {
  description = "PostgreSQL master username"
  type        = string
  sensitive   = true
}

variable "db_password" {
  description = "PostgreSQL master password — use Secrets Manager in production"
  type        = string
  sensitive   = true
}

variable "redis_node_type" {
  description = "ElastiCache Redis node type"
  type        = string
  default     = "cache.t3.micro"
}

variable "pod_bucket_name" {
  description = "S3 bucket name for POD photo uploads"
  type        = string
}
