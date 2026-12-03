output "attacker_public_ip" {
  description = "Changes after every stop and start. Run: terraform apply -refresh-only"
  value       = aws_instance.attacker.public_ip
}

output "target_private_ip" {
  description = "The only address your scans may target."
  value       = aws_instance.target.private_ip
}

output "ssh_tunnel_command" {
  description = "Run on your laptop. Juice Shop: http://localhost:3000, VAmPI: http://localhost:5001"
  value       = "ssh -i ${var.key_path} -N -L 127.0.0.1:3000:${local.target_ip}:3000 -L 127.0.0.1:5001:${local.target_ip}:5000 ubuntu@${aws_instance.attacker.public_ip}"
}

output "ssh_attacker_command" {
  value = "ssh -i ${var.key_path} ubuntu@${aws_instance.attacker.public_ip}"
}

output "ssh_target_command" {
  description = "Jumps through the attacker, so the private key never leaves your laptop."
  value       = "ssh -i ${var.key_path} -o ProxyCommand=\"ssh -i ${var.key_path} -W %h:%p ubuntu@${aws_instance.attacker.public_ip}\" ubuntu@${local.target_ip}"
}
