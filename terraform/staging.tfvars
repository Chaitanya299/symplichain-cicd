# Staging environment values
environment       = "staging"
aws_region        = "ap-south-1"
ec2_instance_type = "t3.small"      # smaller instance for staging
rds_instance_class = "db.t3.micro"
redis_node_type   = "cache.t3.micro"

# Fill these in with your actual IDs
vpc_id             = "vpc-xxxxxxxxxxxxxxxxx"
private_subnet_id  = "subnet-xxxxxxxxxxxxxxxxx"
private_subnet_ids = ["subnet-xxxxxxxxxxxxxxxxx", "subnet-yyyyyyyyyyyyyyyyy"]
ec2_ami_id         = "ami-0f58b397bc5c1f2e8"  # Ubuntu 22.04 ap-south-1
ec2_key_name       = "symplichain-staging-key"
nginx_private_ip   = "10.0.1.0/32"
bastion_cidr       = "10.0.0.10/32"
pod_bucket_name    = "symplichain-pod-uploads-staging"
