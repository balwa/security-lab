data "aws_ssm_parameter" "ubuntu_2204" {
  name = "/aws/service/canonical/ubuntu/server/22.04/stable/current/amd64/hvm/ebs-gp2/ami-id"
}

locals {
  scripts = "${path.module}/../scripts"

  # Files copied onto each VM by cloud-init: destination => [source, mode].
  attacker_files = {
    "/opt/lab/attacker-init.sh" = ["attacker-init.sh", "0755"]
    "/opt/lab/check-lab.sh"     = ["check-lab.sh", "0755"]
    "/opt/lab/wordlist.txt"     = ["wordlist.txt", "0644"]
  }

  target_files = {
    "/opt/lab/target-init.sh"                  = ["target-init.sh", "0755"]
    "/opt/lab/docker-compose.yml"              = ["docker-compose.yml", "0644"]
    "/opt/lab/docker-user-rules.sh"            = ["docker-user-rules.sh", "0755"]
    "/opt/lab/vampi-init.sh"                   = ["vampi-init.sh", "0755"]
    "/etc/systemd/system/lab-firewall.service" = ["lab-firewall.service", "0644"]
    "/etc/systemd/system/lab-stack.service"    = ["lab-stack.service", "0644"]
  }

  attacker_user_data = join("\n", ["#cloud-config", yamlencode({
    write_files = [for dest, f in local.attacker_files : {
      path        = dest
      permissions = f[1]
      encoding    = "b64"
      content     = filebase64("${local.scripts}/${f[0]}")
    }]
    runcmd = [["/opt/lab/attacker-init.sh", local.attacker_alt_ip, local.target_ip]]
  })])

  target_user_data = join("\n", ["#cloud-config", yamlencode({
    write_files = [for dest, f in local.target_files : {
      path        = dest
      permissions = f[1]
      encoding    = "b64"
      content     = filebase64("${local.scripts}/${f[0]}")
    }]
    runcmd = [["/opt/lab/target-init.sh"]]
  })])
}

# No iam_instance_profile on either instance: the VMs hold no AWS credentials.

resource "aws_instance" "attacker" {
  ami                         = data.aws_ssm_parameter.ubuntu_2204.insecure_value
  instance_type               = "t3.small"
  key_name                    = "vockey"
  subnet_id                   = aws_subnet.public.id
  private_ip                  = local.attacker_ip
  secondary_private_ips       = [local.attacker_alt_ip]
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.attacker.id]
  user_data_base64            = base64gzip(local.attacker_user_data)

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 16
    encrypted   = true
  }

  tags = { Name = "security-lab-attacker" }

  # The SSM "current" AMI moves over time. Without this, a later apply would
  # replace the VM and erase student work. Use -replace to rebuild on purpose.
  lifecycle {
    ignore_changes = [ami, user_data_base64]
  }

  depends_on = [
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.attacker_web,
  ]
}

resource "aws_instance" "target" {
  ami           = data.aws_ssm_parameter.ubuntu_2204.insecure_value
  instance_type = "t3.medium"
  key_name      = "vockey"
  subnet_id     = aws_subnet.public.id
  private_ip    = local.target_ip

  # A public address is needed for outbound downloads without a NAT gateway.
  # The target security group allows nothing inbound from the internet.
  associate_public_ip_address = true
  vpc_security_group_ids      = [aws_security_group.target.id]
  user_data_base64            = base64gzip(local.target_user_data)

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }

  credit_specification {
    cpu_credits = "standard"
  }

  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
  }

  tags = { Name = "security-lab-target" }

  lifecycle {
    ignore_changes = [ami, user_data_base64]
  }

  depends_on = [
    aws_route_table_association.public,
    aws_vpc_security_group_egress_rule.target_web,
  ]
}
