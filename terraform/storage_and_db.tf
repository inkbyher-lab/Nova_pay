resource "random_id" "bucket_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "alb_logs" {
  bucket = "alb-logs${random_id.bucket_suffix.hex}"
}

resource "aws_db_instance" "db_instance" {
  identifier             = "atlas-db"
  allocated_storage      = 5
  max_allocated_storage  = 15
  engine                 = "mysql"
  engine_version         = "8.0"
  instance_class         = "db.t3.micro"
  parameter_group_name   = "default.mysql.0"
  db_name                = "rds-db"
  username               = "master-db-admin"
  password               = aws_secretsmanager_secret_version.db_secret_password.secret_string
  skip_final_snapshot    = true
  db_subnet_group_name   = aws_db_subnet_group.db_sgroup.name
  vpc_security_group_ids = [aws_security_group.rds_sg.id]

  deletion_protection = false
}