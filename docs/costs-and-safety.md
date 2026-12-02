# Coûts, sécurité et bonnes pratiques

## 1. Offre gratuite AWS et crédits

- Les informations observées précédemment (offre gratuite *Free plan*, solde dû à 0 USD, 100 USD de crédits) datent d'une vérification passée : **revérifiez toujours votre plan et votre solde actuel** dans la console AWS avant un déploiement.
- **Ne cliquez jamais sur « Mettre à niveau » (*Upgrade*)** pour ce TP.
- L'instance `t3.micro` et surtout l'**Application Load Balancer (ALB)** consomment des crédits tant qu'ils restent actifs. Lancez `terraform destroy` dès que vos tests et captures sont terminés.
- Ce TP ne crée **pas** de *NAT Gateway* ni de base de données afin d'éviter des coûts continus inutiles.

## 2. Authentification AWS sans secrets dans Git

- La connexion utilise `aws login` (identifiants temporaires gérés par AWS CLI, renouvelables sans copier de clé secrète dans le code).
- **Ne créez pas** de clés d'accès permanentes (`AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY`) et ne collez jamais de jetons, mots de passe ou identifiants de compte dans les fichiers, commits ou discussions.
- Ne publiez jamais la sortie complète de `aws sts get-caller-identity`, car elle contient l'identifiant de votre compte AWS.

## 3. Restriction de l'accès SSH

- Le port 22 (SSH) ne doit **jamais** être ouvert à `0.0.0.0/0` (tout Internet). La variable `admin_cidr` bloque explicitement cette valeur.
- Par défaut, `admin_cidr = "127.0.0.1/32"` empêche toute connexion SSH externe.
- Pour activer SSH réellement :
  1. Créez ou utilisez une paire de clés EC2 dans la région `eu-north-1` et renseignez `key_pair_name` dans `terraform.tfvars`.
  2. Remplacez `admin_cidr` par votre adresse IP publique suivie de `/32` (exemple : `203.0.113.10/32`).

## 4. Gestion de l'état Terraform (`terraform.tfstate`)

- L'état Terraform est stocké **localement** dans `terraform.tfstate` (ignoré par `.gitignore`).
- **Une seule personne à la fois** doit exécuter `terraform apply` ou `terraform destroy` sur l'infrastructure du TP. Si deux coéquipiers lancent `apply` chacun de leur côté avec des états locaux différents, ils créeront des ressources en double ou entreront en conflit.
- Ne poussez jamais `terraform.tfstate`, `terraform.tfstate.backup`, `.terraform/` ou `terraform.tfvars` sur GitHub.
