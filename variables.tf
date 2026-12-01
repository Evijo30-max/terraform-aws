variable "project_name" {
  description = "Prefixe court utilise dans les noms AWS."
  type        = string
  default     = "tp3-iac"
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
}

variable "public_subnet_cidrs" {
  description = "Deux plages pour les sous-reseaux publics."
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "Deux plages pour les sous-reseaux prives."
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
}

variable "admin_cidr" {
  description = "Votre adresse IP publique suivie de /32, autorisee en SSH (exemple: 203.0.113.10/32)."
  type        = string
  default     = "127.0.0.1/32"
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
