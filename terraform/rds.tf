# RDS PostgreSQL — managed database, no manual patching needed

resource "aws_db_subnet_group" "main" {
  name       = "${var.project_name}-db-subnet-${var.environment}"
  subnet_ids = var.private_subnet_ids

  tags = {
    Name        = "${var.project_name}-db-subnet"
    Environment = var.environment
  }
}

resource "aws_security_group" "rds_sg" {
  name        = "${var.project_name}-rds-sg-${var.environment}"
  description = "Allow PostgreSQL only from app EC2 instances"
  vpc_id      = var.vpc_id

  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]  # only app servers, not public
  }

  tags = {
    Environment = var.environment
  }
}

resource "aws_db_instance" "postgres" {
  identifier        = "${var.project_name}-db-${var.environment}"
  engine            = "postgres"
  engine_version    = "15.4"
  instance_class    = var.rds_instance_class
  allocated_storage = 20
  storage_type      = "gp3"

  db_name  = "symplichain"
  username = var.db_username
  password = var.db_password  # in prod, pull from Secrets Manager instead

  db_subnet_group_name   = aws_db_subnet_group.main.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]

  # Never expose RDS to the internet
  publicly_accessible = false

  # Automated backups — 7 day retention
  backup_retention_period = 7
  backup_window           = "03:00-04:00"  # 3 AM IST offset

  # Enable deletion protection on prod — prevents accidental terraform destroy
  deletion_protection = var.environment == "prod" ? true : false

  skip_final_snapshot = var.environment == "staging" ? true : false

  tags = {
    Name        = "${var.project_name}-rds"
    Environment = var.environment
  }
}
