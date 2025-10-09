# Database Tier Configuration

# DB Subnet Group
resource "aws_db_subnet_group" "db_subnet_group" {
  name       = "db-subnet-group"
  subnet_ids = [aws_subnet.private_subnet_1.id, aws_subnet.private_subnet_2.id]

  tags = {
    Name = "db-subnet-group"
  }
}

# Master RDS Instance
resource "aws_db_instance" "database_master" {
  identifier           = "database-master"
  db_name             = var.db_name
  allocated_storage    = 20
  storage_type        = "gp2"
  engine              = "mysql"
  engine_version      = "8.0"
  instance_class      = "db.t3.micro"
  username            = var.db_username
  password            = var.db_password
  skip_final_snapshot = true
  availability_zone   = "eu-west-2a"

  vpc_security_group_ids = [aws_security_group.db_sg.id]
  db_subnet_group_name   = aws_db_subnet_group.db_subnet_group.name
  parameter_group_name   = aws_db_parameter_group.db_parameter_group.name

  # Required settings for replication
  backup_retention_period = 7
  backup_window          = "03:00-04:00"
  multi_az               = false

  # Encryption configuration
  storage_encrypted   = true  # Will use AWS managed key by default

  tags = {
    Name = "database-master"
    Role = "primary-write"
    Description = "Primary database - handles all write operations"
  }
}

# Read Replica RDS Instance
resource "aws_db_instance" "database_slave" {
  identifier              = "database-slave"
  instance_class         = "db.t3.micro"
  skip_final_snapshot    = true
  availability_zone      = "eu-west-2b"
  replicate_source_db    = aws_db_instance.database_master.arn
  parameter_group_name   = aws_db_parameter_group.db_parameter_group.name

  tags = {
    Name = "database-slave-replica"
    Role = "replica-readonly"
    Description = "Read replica - handles read-only operations"
  }
}

# RDS Parameter Group
resource "aws_db_parameter_group" "db_parameter_group" {
  family = "mysql8.0"
  name   = "app-db-parameter-group"

  parameter {
    name  = "character_set_server"
    value = "utf8mb4"
  }

  parameter {
    name  = "collation_server"
    value = "utf8mb4_unicode_ci"
  }

  tags = {
    Name = "app-db-parameter-group"
  }
}

