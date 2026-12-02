# Guide de déploiement pas à pas (Runbook)

Ce document décrit les trois étapes du déploiement sur AWS : l'infrastructure de base (Étape A), l'ajout du Load Balancer pour la tâche 12 (Étape B) et le nettoyage final (Étape C).

> [!IMPORTANT]
> **Avant de commencer**
> 1. Vérifiez dans la console AWS (Paramètres / Facturation) que le projet du TP est toujours sur l'offre gratuite (*Free plan*) et consultez votre solde de crédits. **Ne cliquez pas sur « Mettre à niveau » (*Upgrade*).**
> 2. Vérifiez que vous êtes connecté au bon projet AWS dans la région `eu-north-1`.
> 3. Assurez-vous qu'une seule personne du groupe exécute `apply` ou `destroy` depuis un état local donné.

---

## Préparation locale (ne crée rien dans AWS)

1. Copiez le fichier exemple si `terraform.tfvars` n'existe pas encore :
   ```powershell
   Copy-Item terraform.tfvars.example terraform.tfvars
   ```
   Laissez `enable_load_balancer = false` pour l'Étape A. Si vous n'utilisez pas SSH, gardez `admin_cidr = "127.0.0.1/32"` et laissez `key_pair_name` commenté.

2. Vérifiez ou renouvelez votre session AWS temporaire (ouvre le navigateur si nécessaire) :
   ```powershell
   aws login
   ```
   Sélectionnez le projet AWS du TP.

3. Vérifiez que la session pointe sur la région `eu-north-1` :
   ```powershell
   aws configure get region
   ```
   La sortie attendue est `eu-north-1`.

4. Vérifiez la syntaxe locale :
   ```powershell
   terraform fmt
   terraform validate
   ```
   Résultat attendu : `Success! The configuration is valid.`

---

## Étape A — Infrastructure de base (sans Load Balancer)

1. **Afficher le plan** (ne crée rien dans AWS) :
   ```powershell
   terraform plan
   ```
   Vérifiez que le plan annonce la création de la VPC, de 4 sous-réseaux (2 publics, 2 privés), des tables de routage, de l'Internet Gateway, du groupe de sécurité `web` et d'une instance EC2.

2. **Appliquer après relecture du plan** (crée de vraies ressources AWS et consomme des crédits) :
   ```powershell
   terraform apply
   ```
   Relisez le résumé affiché, puis tapez `yes` uniquement si tout correspond au TP.

3. **Attendre le démarrage de Nginx** (environ 1 à 3 minutes après la fin de `apply`), puis récupérer l'URL :
   ```powershell
   terraform output -raw application_url
   ```
   Ouvrez cette URL (`http://<ip-publique>`) dans votre navigateur : la page de démonstration **TP3 : Infrastructure as Code avec Terraform (Groupe 3)** doit s'afficher.

4. **Vérifier dans la console AWS** (région `eu-north-1`) :
   - VPC, les 4 sous-réseaux et les tables de routage (publique avec route `0.0.0.0/0 -> igw`, privée sans route Internet).
   - Instance EC2 en état *Running* et groupe de sécurité.

---

## Étape B — Ajout du Load Balancer (tâche 12)

1. Dans `terraform.tfvars`, décommentez ou ajoutez :
   ```hcl
   enable_load_balancer = true
   ```

2. **Afficher le nouveau plan** (ne modifie rien dans AWS) :
   ```powershell
   terraform plan
   ```
   Vérifiez que Terraform ajoute le groupe de sécurité de l'ALB, l'ALB (`aws_lb`), le groupe cible (`aws_lb_target_group`), l'attachement EC2, l'écouteur HTTP, et met à jour le groupe de sécurité de l'EC2 pour n'accepter HTTP (port 80) que depuis l'ALB.

3. **Appliquer après relecture** (ajoute des ressources AWS et consomme des crédits) :
   ```powershell
   terraform apply
   ```
   Tapez `yes` pour confirmer.

4. **Vérifier l'ALB et le health check** :
   - Attendez 2 à 3 minutes que la cible passe à l'état *Healthy* dans la console AWS (EC2 → Target Groups).
   - Récupérez la nouvelle URL :
     ```powershell
     terraform output -raw application_url
     ```
   - Ouvrez cette URL (`http://<nom-dns-alb>`) : la même page Nginx doit s'afficher.
   - Rappel : il n'y a qu'une seule instance EC2 cible ; l'ALB prouve le routage HTTP et la vérification de santé, pas la répartition entre plusieurs serveurs.

---

## Étape C — Nettoyage final (tâche 13)

> [!CAUTION]
> Capturez toutes vos preuves (captures d'écran et sorties de commandes) **avant** de lancer `terraform destroy`.

1. **Prévisualiser la suppression** :
   ```powershell
   terraform plan -destroy
   ```
   Vérifiez que seules les ressources de votre TP sont listées.

2. **Détruire l'infrastructure** :
   ```powershell
   terraform destroy
   ```
   Tapez `yes` pour confirmer.

3. **Vérifier dans la console AWS** que l'instance EC2, l'ALB et la VPC du TP ont bien été supprimés. Ne supprimez pas le projet AWS lui-même.

---

## Liste de contrôle des preuves à capturer pour le rendu

- [ ] Sortie d'un `terraform plan` réussi.
- [ ] Résultat de `terraform apply` (Étape A) et sorties `terraform output` (sans exposer d'identifiant de compte sensible si le professeur ne le demande pas).
- [ ] Capture de la page web Nginx de démonstration accessible via l'IP publique.
- [ ] Captures de la console AWS montrant la VPC, les sous-réseaux publics/privés, l'instance EC2 et le groupe de sécurité.
- [ ] Capture de la page web via le DNS de l'ALB et du *Target Group* montrant la cible *Healthy* (Étape B).
- [ ] Résultat final de `terraform destroy` confirmant la suppression des ressources.
