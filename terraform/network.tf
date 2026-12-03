locals {
  vpc_cidr    = "10.20.0.0/16"
  subnet_cidr = "10.20.1.0/24"

  # Fixed addresses. Handouts and the capture answer key depend on them.
  attacker_ip     = "10.20.1.10"
  attacker_alt_ip = "10.20.1.11"
  target_ip       = "10.20.1.20"
}

resource "aws_vpc" "lab" {
  cidr_block           = local.vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = { Name = "security-lab" }
}

resource "aws_internet_gateway" "lab" {
  vpc_id = aws_vpc.lab.id

  tags = { Name = "security-lab" }
}

resource "aws_subnet" "public" {
  vpc_id            = aws_vpc.lab.id
  cidr_block        = local.subnet_cidr
  availability_zone = "us-east-1a"

  # Public addresses are requested per instance in compute.tf.
  map_public_ip_on_launch = false

  tags = { Name = "security-lab-public" }
}

resource "aws_route_table" "public" {
  vpc_id = aws_vpc.lab.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.lab.id
  }

  tags = { Name = "security-lab-public" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}
