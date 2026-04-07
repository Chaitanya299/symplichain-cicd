# S3 Buckets + CloudFront
# Two buckets: static frontend assets, and POD (Proof of Delivery) photo uploads

# --- Frontend static assets bucket ---
resource "aws_s3_bucket" "frontend" {
  bucket = "${var.project_name}-frontend-${var.environment}"

  tags = {
    Name        = "${var.project_name}-frontend"
    Environment = var.environment
  }
}

resource "aws_s3_bucket_public_access_block" "frontend" {
  bucket = aws_s3_bucket.frontend.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  # CloudFront accesses this via OAC, not public — so we block public access
}

resource "aws_cloudfront_distribution" "frontend" {
  origin {
    domain_name              = aws_s3_bucket.frontend.bucket_regional_domain_name
    origin_id                = "S3-${aws_s3_bucket.frontend.bucket}"
    origin_access_control_id = aws_cloudfront_origin_access_control.main.id
  }

  enabled             = true
  default_root_object = "index.html"

  # SPA routing — return index.html for all 404s so React Router works
  custom_error_response {
    error_code         = 404
    response_code      = 200
    response_page_path = "/index.html"
  }

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${aws_s3_bucket.frontend.bucket}"
    viewer_protocol_policy = "redirect-to-https"

    forwarded_values {
      query_string = false
      cookies { forward = "none" }
    }
  }

  restrictions {
    geo_restriction { restriction_type = "none" }
  }

  viewer_certificate {
    cloudfront_default_certificate = true
  }

  tags = {
    Environment = var.environment
  }
}

resource "aws_cloudfront_origin_access_control" "main" {
  name                              = "${var.project_name}-oac-${var.environment}"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# --- POD photo uploads bucket ---
resource "aws_s3_bucket" "pod_uploads" {
  bucket = "${var.project_name}-pod-uploads-${var.environment}"

  tags = {
    Name        = "${var.project_name}-pod-uploads"
    Environment = var.environment
  }
}

resource "aws_s3_bucket_public_access_block" "pod_uploads" {
  bucket = aws_s3_bucket.pod_uploads.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
  # EC2 instance profile IAM role accesses this, never public
}

# Lifecycle rule — move old POD photos to cheaper storage after 90 days
resource "aws_s3_bucket_lifecycle_configuration" "pod_uploads" {
  bucket = aws_s3_bucket.pod_uploads.id

  rule {
    id     = "archive-old-pods"
    status = "Enabled"

    transition {
      days          = 90
      storage_class = "STANDARD_IA"
    }
  }
}
