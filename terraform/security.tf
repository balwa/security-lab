resource "aws_security_group" "attacker" {
  name        = "security-lab-attacker"
  description = "SSH from the student only"
  vpc_id      = aws_vpc.lab.id

  tags = { Name = "security-lab-attacker" }
}

resource "aws_security_group" "target" {
  name        = "security-lab-target"
  description = "Reachable only from the attacker"
  vpc_id      = aws_vpc.lab.id

  tags = { Name = "security-lab-target" }
}

resource "aws_vpc_security_group_ingress_rule" "attacker_ssh" {
  security_group_id = aws_security_group.attacker.id
  description       = "SSH from the student"
  cidr_ipv4         = var.student_cidr
  ip_protocol       = "tcp"
  from_port         = 22
  to_port           = 22
}

resource "aws_vpc_security_group_egress_rule" "attacker_web" {
  for_each = toset(["80", "443"])

  security_group_id = aws_security_group.attacker.id
  description       = "Package and tool downloads"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = tonumber(each.value)
  to_port           = tonumber(each.value)
}

resource "aws_vpc_security_group_egress_rule" "attacker_vpc" {
  security_group_id = aws_security_group.attacker.id
  description       = "All traffic inside the VPC"
  cidr_ipv4         = local.vpc_cidr
  ip_protocol       = "-1"
}

# 22 = SSH via the attacker, 3000 = Juice Shop, 5000 = VAmPI.
resource "aws_vpc_security_group_ingress_rule" "target_from_attacker" {
  for_each = toset(["22", "3000", "5000"])

  security_group_id            = aws_security_group.target.id
  description                  = "From the attacker only"
  referenced_security_group_id = aws_security_group.attacker.id
  ip_protocol                  = "tcp"
  from_port                    = tonumber(each.value)
  to_port                      = tonumber(each.value)
}

resource "aws_vpc_security_group_egress_rule" "target_web" {
  for_each = toset(["80", "443"])

  security_group_id = aws_security_group.target.id
  description       = "Host package and image downloads"
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "tcp"
  from_port         = tonumber(each.value)
  to_port           = tonumber(each.value)
}
