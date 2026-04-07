# Outputs — useful to grab after terraform apply

output "blue_ec2_private_ip" {
  description = "Private IP of Blue EC2 instance"
  value       = aws_instance.blue.private_ip
}

output "green_ec2_private_ip" {
  description = "Private IP of Green EC2 instance"
  value       = aws_instance.green.private_ip
}

output "rds_endpoint" {
  description = "RDS PostgreSQL endpoint"
  value       = aws_db_instance.postgres.endpoint
  sensitive   = true
}

output "redis_endpoint" {
  description = "ElastiCache Redis endpoint"
  value       = aws_elasticache_cluster.redis.cache_nodes[0].address
}

output "cloudfront_domain" {
  description = "CloudFront distribution domain for the frontend"
  value       = aws_cloudfront_distribution.frontend.domain_name
}

output "pod_bucket_name" {
  description = "S3 bucket name for POD uploads"
  value       = aws_s3_bucket.pod_uploads.bucket
}
