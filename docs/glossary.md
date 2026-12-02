# Glossaire pour débutants

Ce glossaire explique simplement les termes utilisés dans ce TP, avec un exemple concret tiré du projet.

## Concepts AWS et réseau

- **VPC (*Virtual Private Cloud*)** : votre réseau privé isolé dans AWS.
  *Exemple dans le TP* : `tp3-iac-vpc` utilise la plage d'adresses `10.0.0.0/16`.
- **Sous-réseau (*Subnet*)** : une tranche d'adresses IP à l'intérieur d'une VPC.
  *Exemple dans le TP* : `10.0.1.0/24` (public 1) et `10.0.11.0/24` (privé 1).
- **Sous-réseau public vs privé** : un sous-réseau **public** possède une route vers une *Internet Gateway* ; un sous-réseau **privé** n'a pas de route vers Internet.
- **Internet Gateway (IGW)** : le point de passage qui relie la VPC à Internet. Sans elle, les ressources du sous-réseau public ne seraient pas joignables depuis votre navigateur.
- **Table de routage (*Route Table*)** : la liste des règles qui indiquent où envoyer le trafic réseau.
- **CIDR (*Classless Inter-Domain Routing*)** : une notation pour écrire une plage d'adresses IP, comme `10.0.0.0/16` (grand réseau) ou `203.0.113.10/32` (une seule adresse IP précise).
- **Groupe de sécurité (*Security Group*)** : un pare-feu virtuel attaché à une ressource (comme l'EC2 ou l'ALB) qui autorise ou bloque les ports entrants (ex. port 80 pour HTTP, port 22 pour SSH).
- **Instance EC2** : une machine virtuelle dans AWS. Ici, une machine Ubuntu 24.04 de taille `t3.micro` qui exécute le serveur web Nginx.
- **AMI (*Amazon Machine Image*)** : le modèle de système d'exploitation utilisé pour démarrer l'instance EC2 (ici l'image officielle Ubuntu 24.04 de Canonical).
- **Application Load Balancer (ALB)** : un point d'entrée HTTP unique qui reçoit les requêtes des visiteurs et les transmet à un ou plusieurs serveurs cibles après avoir vérifié qu'ils répondent (*health check*).

## Concepts Terraform

- **`terraform init`** : prépare le dossier et télécharge le fournisseur AWS. Ne crée rien dans AWS.
- **`terraform fmt`** : remet en forme les fichiers `.tf` pour qu'ils restent propres et lisibles.
- **`terraform validate`** : vérifie localement que la syntaxe et les types de variables sont corrects.
- **`terraform plan`** : compare vos fichiers `.tf` avec l'état actuel dans AWS et affiche la liste des créations, modifications ou suppressions prévues, sans rien exécuter.
- **`terraform apply`** : exécute réellement le plan dans AWS (crée, modifie ou supprime des ressources).
- **`terraform destroy`** : supprime toutes les ressources AWS gérées par le fichier d'état local.
- **État Terraform (`terraform.tfstate`)** : fichier JSON local qui enregistre les identifiants des ressources créées. Il ne doit jamais être envoyé sur GitHub.

## Concepts Git et GitHub

- **Staging (`git add`)** : sélectionner précisément les fichiers modifiés que vous voulez inclure dans le prochain enregistrement.
- **Commit (`git commit`)** : enregistrer un lot cohérent de modifications dans votre historique Git local, avec un message explicatif.
- **Push (`git push`)** : envoyer vos commits locaux vers le dépôt distant sur GitHub.
- **Branche et Pull Request (PR)** : travailler sur une branche séparée permet à un coéquipier de proposer ses modifications et de les faire relire avant de les fusionner dans `main`.
