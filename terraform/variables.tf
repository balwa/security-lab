variable "student_cidr" {
  description = "Your public IPv4 address as a /32, for example 203.0.113.7/32. Only this address can SSH to the attacker."
  type        = string

  validation {
    condition     = can(cidrhost(var.student_cidr, 0)) && can(regex("^([0-9]{1,3}\\.){3}[0-9]{1,3}/32$", var.student_cidr)) && var.student_cidr != "0.0.0.0/32"
    error_message = "student_cidr must be a single IPv4 address written as a /32."
  }
}

variable "key_path" {
  description = "Path on your laptop to the vockey private key. Used only to print SSH commands."
  type        = string
  default     = "~/Downloads/labsuser.pem"
}
