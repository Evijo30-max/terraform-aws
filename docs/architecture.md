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

### Étape A — Sans Load Balancer (`enable_load_balancer = false`)

```text
Visiteur (HTTP :80)
   └─▶ Internet Gateway
          └─▶ Sous-réseau public 1
                 └─▶ Security Group EC2 (autorise HTTP depuis 0.0.0.0/0)
                        └─▶ Instance EC2 Ubuntu + Nginx
```

### Étape B — Avec Load Balancer (`enable_load_balancer = true`)

```text
Visiteur (HTTP :80)
   └─▶ Internet Gateway
          └─▶ Application Load Balancer (dans Public 1 et Public 2)
                 └─▶ Security Group ALB (autorise HTTP depuis 0.0.0.0/0)
                        └─▶ Security Group EC2 (autorise HTTP UNIQUEMENT depuis le Security Group ALB)
                               └─▶ Instance EC2 Ubuntu + Nginx
```

## Ce que cette architecture prouve (et ce qu'elle ne prouve pas)

- **Prouvé** : création reproductible d'une VPC segmentée (public/privé), exposition contrôlée par groupes de sécurité, démarrage automatisé d'un serveur web Nginx, et passage d'un accès direct à un accès derrière un ALB avec vérification de santé (*health check* sur `/`).
- **Non prouvé** : la répartition de charge entre plusieurs serveurs (il n'y a qu'une seule instance EC2 cible), la haute disponibilité applicative sur deux serveurs, le chiffrement HTTPS, ou l'accès sortant depuis les sous-réseaux privés (volontairement sans NAT Gateway).
