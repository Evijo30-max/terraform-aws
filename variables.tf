variable "project_name" {
  description = "Prefixe court utilise dans les noms AWS (24 caracteres max, minuscules, chiffres et tirets)."
  type        = string
  default     = "tp3-iac"

  validation {
    condition     = length(var.project_name) >= 2 && length(var.project_name) <= 24 && can(regex("^[a-z0-9]([a-z0-9-]*[a-z0-9])?$", var.project_name))
    error_message = "project_name doit contenir entre 2 et 24 caracteres (minuscules, chiffres et tirets uniquement, sans tiret au debut ou a la fin)."
  }
}

variable "aws_region" {
  description = "Region AWS qui contient les ressources du TP."
  type        = string
  default     = "eu-north-1"
}

variable "instance_type" {
  description = "Type de l'instance EC2."
  type        = string
  default     = "t3.micro"
}

variable "vpc_cidr" {
  description = "Plage d'adresses de la VPC."
  type        = string
  default     = "10.0.0.0/16"

  validation {
    condition     = can(cidrhost(var.vpc_cidr, 0))
    error_message = "vpc_cidr doit etre une plage CIDR IPv4 valide (exemple: 10.0.0.0/16)."
  }
}

variable "public_subnet_cidrs" {
  description = "Deux plages pour les sous-reseaux publics."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]

  validation {
    condition     = length(var.public_subnet_cidrs) == 2 && alltrue([for c in var.public_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "public_subnet_cidrs doit contenir exactement 2 plages CIDR IPv4 valides."
  }
}

variable "private_subnet_cidrs" {
  description = "Deux plages pour les sous-reseaux prives."
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]

  validation {
    condition     = length(var.private_subnet_cidrs) == 2 && alltrue([for c in var.private_subnet_cidrs : can(cidrhost(c, 0))])
    error_message = "private_subnet_cidrs doit contenir exactement 2 plages CIDR IPv4 valides."
  }
}

variable "admin_cidr" {
  description = "Votre adresse IP publique suivie de /32, autorisee en SSH (exemple: 203.0.113.10/32). Ne jamais utiliser 0.0.0.0/0."
  type        = string
  default     = "127.0.0.1/32"

  validation {
    condition     = can(cidrhost(var.admin_cidr, 0)) && var.admin_cidr != "0.0.0.0/0"
    error_message = "admin_cidr doit etre un CIDR IPv4 valide et ne doit jamais etre 0.0.0.0/0."
  }
}

variable "key_pair_name" {
  description = "Nom d'une cle EC2 deja creee dans AWS. Laisser null si SSH n'est pas necessaire."
  type        = string
  default     = null
  nullable    = true
}

variable "enable_load_balancer" {
  description = "Active le load balancer pour l'etape 12. Cela ajoute un cout AWS."
  type        = bool
  default     = false
}
