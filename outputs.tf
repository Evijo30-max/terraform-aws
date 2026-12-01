output "vpc_id" {
  description = "Identifiant de la VPC creee."
  value       = aws_vpc.tp.id
}

output "public_subnet_ids" {
  description = "Identifiants des deux sous-reseaux publics."
  value       = aws_subnet.public[*].id
}

output "private_subnet_ids" {
  description = "Identifiants des deux sous-reseaux prives. Ils n'ont pas de route vers Internet."
  value       = aws_subnet.private[*].id
}

output "instance_id" {
  description = "Identifiant de l'instance EC2."
  value       = aws_instance.web.id
}

output "application_url" {
  description = "URL HTTP a ouvrir dans le navigateur apres le demarrage de Nginx."
  value       = var.enable_load_balancer ? "http://${aws_lb.web[0].dns_name}" : "http://${aws_instance.web.public_ip}"
}

output "ssh_command" {
  description = "Commande SSH indicative; elle requiert une cle EC2 et le CIDR admin autorise."
  value       = var.key_pair_name == null ? "Definir key_pair_name et admin_cidr avant une connexion SSH." : "ssh -i <chemin-vers-votre-cle.pem> ubuntu@${aws_instance.web.public_ip}"
}
