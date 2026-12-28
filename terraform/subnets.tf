resource "aws_subnet" "private_a" {
  vpc_id            = aws_vpc.novapay_vpc.id
  cidr_block        = "10.0.30.0/24"
  availability_zone = "us-west-2a"
}

resource "aws_subnet" "private_b" {
  vpc_id            = aws_vpc.novapay_vpc.id
  cidr_block        = "10.0.31.0/24"
  availability_zone = "us-west-2b"
}

resource "aws_subnet" "private_db_a" {
  vpc_id            = aws_vpc.novapay_vpc.id
  cidr_block        = "10.0.40.0/24"
  availability_zone = "us-west-2a"
}

resource "aws_subnet" "private_db_b" {
  vpc_id            = aws_vpc.novapay_vpc.id
  cidr_block        = "10.0.41.0/24"
  availability_zone = "us-west-2b"
}

resource "aws_subnet" "public_a" {
  vpc_id            = aws_vpc.novapay_vpc.id
  cidr_block        = "10.0.20.0/24"
  availability_zone = "us-west-2a"
}

resource "aws_db_subnet_group" "db_sgroup" {
  name       = "db-subnet-group"
  subnet_ids = [aws_subnet.private_db_a, aws_subnet.private_db_b]
}
