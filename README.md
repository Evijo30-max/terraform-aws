# TP3 — Infrastructure as Code avec Terraform (Groupe 3)

Ce dépôt contient la configuration Terraform du TP3 pour déployer une petite infrastructure web sur AWS (région `eu-north-1`, Stockholm) : un réseau privé virtuel (**VPC**), deux sous-réseaux publics, deux sous-réseaux privés, une instance virtuelle **EC2** sous Ubuntu servant une page de démonstration **Nginx**, et un **Application Load Balancer** (**ALB**) optionnel pour l'étape 12.

> [!NOTE]
> **Ce qui est vérifié et ce qui reste à faire**
> - **Vérifié localement** : initialisation Terraform (`hashicorp/aws` v6.74.0), formatage et validation locale de la configuration.
> - **Reste à faire par le groupe** : vérifier le solde de crédits et l'offre gratuite dans la console AWS, exécuter `terraform plan`, approuver puis lancer `terraform apply` (étape de base puis étape 12 avec ALB), capturer les preuves dans la console AWS et nettoyer avec `terraform destroy`. Aucune ressource AWS n'a encore été créée depuis cette session.

---

## Architecture en un coup d'œil

```mermaid
flowchart TB
    Internet["Internet (Visiteur HTTP)"] --> IGW["Internet Gateway (IGW)"]
    IGW -->|"Étape 12 uniquement"| ALB["Application Load Balancer (2 sous-réseaux publics)"]
    IGW -->|"Sans ALB (étape initiale)"| EC2["EC2 Ubuntu + Nginx (sous-réseau public 1)"]
    ALB -->|"Port 80"| EC2

    subgraph VPC["VPC (10.0.0.0/16)"]
        subgraph Pub["Sous-réseaux publics (route 0.0.0.0/0 -> IGW)"]
            Pub1["Public 1 (10.0.1.0/24)"]
            Pub2["Public 2 (10.0.2.0/24)"]
        end
        subgraph Priv["Sous-réseaux privés (route locale uniquement, sans NAT)"]
            Priv1["Privé 1 (10.0.11.0/24)"]
            Priv2["Privé 2 (10.0.12.0/24)"]
        end
    end
```

### Limites pédagogiques importantes

- **Une seule instance EC2 cible** : lorsque le Load Balancer (répartiteur de charge) est activé à l'étape 12, il démontre le routage HTTP et la vérification de santé (*health check*) vers le serveur, mais **il ne démontre pas la répartition de charge entre plusieurs serveurs EC2**.
- **Sous-réseaux privés sans NAT Gateway** : les deux sous-réseaux privés possèdent une table de routage locale explicite sans accès sortant vers Internet. Ils montrent la séparation réseau demandée par le TP, sans héberger de serveur ni créer de *NAT Gateway* (qui générerait des coûts continus).
- **Page Nginx de test** : la page HTML affichée sert uniquement à prouver que le réseau, le serveur et le pare-feu fonctionnent. Elle ne constitue pas une application métier complète.

---

## Glossaire rapide

Pour les définitions détaillées et exemples concrets, consultez [docs/glossary.md](docs/glossary.md).

- **VPC (*Virtual Private Cloud*)** : votre réseau privé virtuel isolé dans AWS.
- **Sous-réseau (*Subnet*)** : une subdivision du VPC. Un sous-réseau **public** a une route vers Internet via l'*Internet Gateway* ; un sous-réseau **privé** n'en a pas.
- **EC2 (*Elastic Compute Cloud*)** : une machine virtuelle dans le cloud AWS (ici Ubuntu 24.04 avec Nginx).
- **Groupe de sécurité (*Security Group*)** : un pare-feu virtuel qui filtre le trafic entrant et sortant d'une ressource.
- **ALB (*Application Load Balancer*)** : un répartiteur de charge HTTP qui reçoit les requêtes publiques sur deux sous-réseaux publics et les transmet au serveur cible.
- **État Terraform (*State*, `terraform.tfstate`)** : le fichier local qui mémorise les ressources réellement créées par Terraform dans AWS.

---

## Rôle des fichiers du dépôt

| Fichier / Dossier | Rôle |
| --- | --- |
| `versions.tf` | Définit la version minimale de Terraform (`>= 1.15.0`) et du fournisseur AWS (`>= 6.23.0, < 7.0.0`), ainsi que la région par défaut (`eu-north-1`). |
| `variables.tf` | Déclare les paramètres configurables (nom de projet, région, plages réseau CIDR, IP SSH autorisée, activation du Load Balancer) avec des règles de validation. |
| `main.tf` | Décrit toute l'infrastructure AWS (VPC, sous-réseaux, tables de routage, groupes de sécurité, EC2 Ubuntu/Nginx, et ALB optionnel). Conservé en un seul fichier pour rester fidèle à la tâche 4 du TP et facile à lire. |
| `outputs.tf` | Affiche les identifiants créés (`vpc_id`, sous-réseaux, `instance_id`), l'URL de test (`application_url`) et la commande SSH indicative. |
| `terraform.tfvars.example` | Modèle de configuration sans secrets à copier vers `terraform.tfvars` (qui est ignoré par Git). |
| `.terraform.lock.hcl` | Verrouille la version exacte du fournisseur AWS (`6.74.0`) pour que toute l'équipe utilise la même version. Doit être conservé dans Git. |
| `.gitignore` | Empêche d'envoyer sur GitHub le dossier `.terraform/`, les fichiers d'état (`*.tfstate*`) et votre vrai fichier `terraform.tfvars`. |
| `docs/` | Documentation détaillée : [architecture](docs/architecture.md), [glossaire](docs/glossary.md), [guide de déploiement](docs/deployment-runbook.md), [coûts et sécurité](docs/costs-and-safety.md) et [guide Git/GitHub](docs/push-guide.md). |
| `collaboration/prompts/` | Quatre prompts prêts à copier pour répartir des tâches documentaires entre coéquipiers. |

---

## Prérequis et vérifications avant déploiement

1. **Outils installés** : Terraform CLI (`>= 1.15.0`, testé avec `1.17.2`) et AWS CLI (`>= 2.32`, testé avec `2.43.1`).
2. **Projet AWS et région** : utilisez le projet AWS existant du groupe dans la région `eu-north-1` (Stockholm). N'utilisez ni clés d'accès permanentes ni secrets dans le dépôt : la connexion se fait via `aws login` (identifiants temporaires).
3. **Vérification du plan et des crédits** : avant tout `terraform apply`, ouvrez les paramètres de facturation de votre projet AWS pour vérifier que vous êtes toujours sur l'offre gratuite (*Free plan*) et consulter le solde de crédits restant. **Ne cliquez jamais sur « Mettre à niveau » (*Upgrade*) pour ce TP.**
4. **SSH (optionnel)** : si vous voulez vous connecter en SSH, créez une paire de clés EC2 dans `eu-north-1` et indiquez votre adresse IP publique suivie de `/32` dans `admin_cidr` (exemple : `203.0.113.10/32`). La valeur par défaut `127.0.0.1/32` bloque volontairement tout accès SSH externe. **N'utilisez jamais `0.0.0.0/0` pour SSH.**

---

## Commandes Windows PowerShell (une étape à la fois)

### A. Commandes locales ou de lecture seule (ne créent rien dans AWS)

1. **Copier le modèle de variables** (à faire une seule fois) :
   ```powershell
   Copy-Item terraform.tfvars.example terraform.tfvars
   ```
   Adaptez ensuite `terraform.tfvars` (au minimum `admin_cidr` si vous utilisez SSH).

2. **Se connecter à AWS avec des identifiants temporaires** (ouvre le navigateur ; choisissez le projet du TP) :
   ```powershell
   aws login
   ```

3. **Initialiser le dossier Terraform** (télécharge le plugin AWS ; ne crée rien dans AWS) :
   ```powershell
   terraform init
   ```

4. **Formater les fichiers `.tf`** (réécriture locale uniquement) :
   ```powershell
   terraform fmt
   ```

5. **Vérifier la syntaxe et la cohérence locale** :
   ```powershell
   terraform validate
   ```

6. **Prévisualiser les changements dans AWS** (contacte AWS en lecture seule, ne crée rien) :
   ```powershell
   terraform plan
   ```

### B. Commandes qui créent, modifient ou suppriment de vraies ressources AWS

> [!WARNING]
> Les deux commandes ci-dessous modifient votre infrastructure réelle dans AWS et consomment des crédits de l'offre gratuite. Vérifiez toujours le résultat de `terraform plan` avant de confirmer par `yes`.

7. **Déployer l'infrastructure** (étape initiale sans ALB, puis étape 12 après avoir mis `enable_load_balancer = true` dans `terraform.tfvars`) :
   ```powershell
   terraform apply
   ```
   Une fois terminé, affichez l'URL de test :
   ```powershell
   terraform output -raw application_url
   ```

8. **Détruire l'infrastructure à la fin du TP (étape 13)** :
   ```powershell
   terraform destroy
   ```

Pour le déroulé complet pas à pas (étape de base, ajout de l'ALB, captures de preuves et nettoyage), suivez [docs/deployment-runbook.md](docs/deployment-runbook.md).
