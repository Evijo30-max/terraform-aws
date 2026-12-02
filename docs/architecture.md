# Architecture du TP3

Ce document détaille les composants créés par Terraform dans `main.tf` et le chemin suivi par le trafic réseau.

## Carte des composants

| Composant | Rôle dans le TP |
| --- | --- |
| **VPC (`aws_vpc.tp`)** | Réseau privé `10.0.0.0/16` avec support DNS activé. |
| **Internet Gateway (`aws_internet_gateway.tp`)** | Porte d'entrée et de sortie entre la VPC et Internet. |
| **2 sous-réseaux publics (`aws_subnet.public`)** | `10.0.1.0/24` et `10.0.2.0/24`, répartis sur deux zones de disponibilité (*Availability Zones*) distinctes. |
| **Table de routage publique (`aws_route_table.public`)** | Envoie tout le trafic Internet (`0.0.0.0/0`) vers l'Internet Gateway. |
| **2 sous-réseaux privés (`aws_subnet.private`)** | `10.0.11.0/24` et `10.0.12.0/24`, sur deux zones de disponibilité. |
| **Table de routage privée (`aws_route_table.private`)** | Routage local à la VPC uniquement (`10.0.0.0/16 -> local`), sans accès Internet et sans *NAT Gateway*. |
| **Groupe de sécurité EC2 (`aws_security_group.web`)** | Autorise SSH (port 22) uniquement depuis `admin_cidr`, et HTTP (port 80) selon l'état du Load Balancer. |
| **Instance EC2 (`aws_instance.web`)** | Machine virtuelle Ubuntu 24.04 (`t3.micro`) dans le premier sous-réseau public, avec Nginx installé au démarrage via `user_data`. |
| **Application Load Balancer (`aws_lb.web`, optionnel)** | Créé uniquement si `enable_load_balancer = true`. Déployé sur les deux sous-réseaux publics, avec son groupe cible (`aws_lb_target_group.web`) et son écouteur HTTP sur le port 80 (`aws_lb_listener.http`). |

## Flux de trafic selon l'étape

La variable `enable_load_balancer` (dans `variables.tf`) et la sortie `application_url` (dans `outputs.tf`) pilotent la bascule entre les deux étapes du TP :

### Étape A — Sans Load Balancer (`enable_load_balancer = false`)

L'utilisateur accède directement à l'instance EC2 via son IP publique (`http://<IP_EC2>`).

```text
Visiteur (HTTP :80)
   └─▶ Internet Gateway (aws_internet_gateway.tp)
          └─▶ Sous-réseau public 1 (10.0.1.0/24)
                 └─▶ Security Group EC2 (aws_security_group.web : HTTP :80 ouvert à 0.0.0.0/0)
                        └─▶ Instance EC2 Ubuntu + Nginx (aws_instance.web)
```

### Étape B — Avec Load Balancer (`enable_load_balancer = true`)

L'utilisateur passe obligatoirement par le nom DNS du Load Balancer (`http://<DNS_ALB>`). Terraform crée l'ALB sur les **deux sous-réseaux publics** (`10.0.1.0/24` et `10.0.2.0/24`) et **remplace** la règle HTTP du groupe de sécurité de l'EC2 : l'accès HTTP direct à l'IP de l'EC2 depuis Internet est bloqué, seul l'ALB peut lui parler.

```text
Visiteur (HTTP :80)
   └─▶ Internet Gateway (aws_internet_gateway.tp)
          └─▶ Application Load Balancer (aws_lb.web sur Public 1 et Public 2)
                 └─▶ Security Group ALB (aws_security_group.alb : HTTP :80 ouvert à 0.0.0.0/0)
                        └─▶ Security Group EC2 (aws_security_group.web : HTTP :80 UNIQUEMENT depuis aws_security_group.alb)
                               └─▶ Instance EC2 Ubuntu + Nginx (aws_instance.web dans Public 1)
```

## Choix pédagogiques clés à connaître pour la soutenance

### Pourquoi une table de routage privée sans *NAT Gateway* ?

- Les sous-réseaux privés (`10.0.11.0/24` et `10.0.12.0/24`) sont associés à `aws_route_table.private`, qui ne contient aucune route vers Internet : le trafic reste strictement limité à la VPC (`10.0.0.0/16 -> local`).
- Une *NAT Gateway* permettrait à des machines privées de sortir sur Internet (pour télécharger des paquets), mais AWS la facture en continu à l'heure et au volume de données. Ne pas en créer démontre **l'isolation réseau demandée par le TP sans coût supplémentaire**.
- C'est aussi pour cette raison que l'instance EC2 (`aws_instance.web`) est placée dans le premier sous-réseau public (`aws_subnet.public[0]`) : elle peut ainsi télécharger et installer Nginx au démarrage (`user_data`), puis répondre en HTTP à l'Étape A.

### Pourquoi une seule instance EC2 derrière l'ALB ?

- AWS impose qu'un Application Load Balancer soit rattaché à au moins **deux sous-réseaux publics dans deux zones de disponibilité distinctes** (ici `10.0.1.0/24` et `10.0.2.0/24`), même si un seul serveur se trouve derrière.
- Avec une seule instance EC2 enregistrée dans `aws_lb_target_group.web`, l'ALB démontre le **routage HTTP** (écouteur sur le port 80) et la **vérification de santé** (*health check* sur `/` attendant un code `200-399`), mais **pas** la répartition de charge entre plusieurs serveurs.

## Ce que cette architecture prouve (et ce qu'elle ne prouve pas)

- **Prouvé** : création reproductible d'une VPC segmentée (public/privé), exposition contrôlée par groupes de sécurité, démarrage automatisé d'un serveur web Nginx, et passage d'un accès direct à un accès derrière un ALB avec vérification de santé (*health check* sur `/`).
- **Non prouvé** : la répartition de charge entre plusieurs serveurs (il n'y a qu'une seule instance EC2 cible), la haute disponibilité applicative sur deux serveurs, le chiffrement HTTPS, ou l'accès sortant depuis les sous-réseaux privés (volontairement sans NAT Gateway).
