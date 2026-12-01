# TP3 — Infrastructure as Code avec Terraform (Groupe 3)

Ce dépôt prépare le TP demandé par le professeur. Il décrit une petite infrastructure AWS avec Terraform : un réseau VPC, deux sous-réseaux publics, deux sous-réseaux privés, un serveur Ubuntu qui affiche une page web, puis un Application Load Balancer que l'on peut ajouter pour l'étape 12.

## Ce que vous allez apprendre

Terraform est un outil qui lit des fichiers déclaratifs (`.tf`) et compare l'infrastructure souhaitée à ce qui existe déjà. `plan` montre les changements proposés, `apply` les crée ou les modifie, et `destroy` supprime les ressources suivies par cet état Terraform.

Dans ce projet, l'instance web est placée dans un sous-réseau public afin de rendre le premier exercice facile à observer. Les sous-réseaux privés sont créés pour montrer la séparation réseau, mais ne reçoivent pas de route vers Internet et n'hébergent pas de serveur. Un NAT Gateway n'est volontairement pas créé : il ajouterait un coût continu pour ce TP.

## Architecture

```text
                         Internet
                            |
                  Internet Gateway (IGW)
                            |
            +---------------+---------------+
            |                               |
       Sous-réseau public 1            Sous-réseau public 2
       EC2 Ubuntu + Nginx               (disponibilité)
            |
       [option étape 12]
       Application Load Balancer

       Sous-réseau privé 1             Sous-réseau privé 2
       (créé, sans route Internet)     (créé, sans route Internet)
```

Quand le load balancer est activé, le trafic HTTP passe par lui. Le groupe de sécurité de l'EC2 n'accepte alors HTTP que depuis le load balancer. SSH est limité au CIDR `admin_cidr`; laissez `key_pair_name` vide si vous ne comptez pas vous connecter en SSH.

## Prérequis

- Terraform installé (version 1.15 ou plus récente) et AWS CLI version 2.32 ou plus récente.
- Un compte AWS. Ne mettez jamais de mot de passe ou de clé AWS dans ce dépôt.
- Un utilisateur/role AWS autorisé à créer les ressources du TP (VPC, sous-réseaux, routes, groupes de sécurité, EC2 et, pour l'étape 12, ELB).
- Pour SSH uniquement : une paire de clés EC2 créée dans la région choisie et l'adresse IP publique de l'étudiant au format `/32`.

La région par défaut est `eu-north-1` (Stockholm), celle indiquée dans la console du compte du groupe. La configuration demande deux zones de disponibilité. Vérifiez que votre compte peut créer une instance `t3.micro` dans cette région; les quotas et disponibilités dépendent du compte.

### Connexion AWS pour ce compte

Ce compte utilise la nouvelle expérience AWS. La connexion temporaire recommandée pour Terraform se fait avec AWS CLI (`aws login`), sans copier de clé secrète AWS dans le projet. La version Terraform du projet et celle du fournisseur AWS sont choisies pour accepter cette méthode.

Après avoir installé AWS CLI 2.32 ou plus récent, ouvrez PowerShell et lancez `aws login`. Une fenêtre de navigateur s'ouvrira pour vous connecter au compte AWS. Ensuite, `aws sts get-caller-identity` permet de confirmer la connexion. Ne publiez pas sa sortie : elle contient l'identifiant du compte.

La console du compte indique actuellement l'offre gratuite, 100 USD de crédits et 183 jours restants. AWS indique que l'offre gratuite n'entraîne pas de frais tant que le compte n'est pas mis à niveau vers une offre payante; l'utilisation des ressources consomme cependant les crédits disponibles. Ne cliquez pas sur « Mettre à niveau » pour ce TP. Suivez le solde dans la page Facturation avant et après les manipulations.

## Démarrage accompagné

Ouvrez un terminal dans ce dossier.

1. Copiez `terraform.tfvars.example` vers `terraform.tfvars`.
2. Remplacez `admin_cidr` par votre IP publique suivie de `/32`, par exemple `198.51.100.25/32`. Si vous n'utilisez pas SSH, gardez la valeur de boucle locale proposée.
3. Connectez-vous à AWS avec `aws login` dans PowerShell.
4. Lancez `terraform init` pour télécharger le fournisseur AWS.
5. Lancez `terraform fmt` pour formater les fichiers.
6. Lancez `terraform validate` pour vérifier la configuration.
7. Lancez `terraform plan` et lisez les ressources qui seront créées. Le plan doit notamment montrer une VPC, quatre sous-réseaux, une instance EC2 et les règles réseau.
8. Quand vous êtes prêt à créer ces ressources, lancez `terraform apply` et examinez le plan affiché avant de répondre `yes`.
9. Après le démarrage de l'instance, ouvrez l'adresse affichée par `terraform output -raw application_url`. Le démarrage de Nginx peut prendre quelques minutes.

## Étape 12 — ajouter le load balancer

Dans `terraform.tfvars`, ajoutez ou modifiez :

```hcl
enable_load_balancer = true
```

Puis relancez `terraform plan`, examinez les changements, et lancez `terraform apply`. Terraform ajoute un Application Load Balancer, son écouteur HTTP, son groupe cible et la vérification de santé. L'adresse de `application_url` devient celle du load balancer. L'ALB est déployé dans les deux sous-réseaux publics, comme l'exige AWS.

Pour revenir à l'étape sans load balancer, réglez l'option sur `false`, puis faites `plan` et `apply`.

## Étape 13 — nettoyage

Lorsque le TP est terminé, lancez `terraform plan -destroy`, examinez le résultat, puis `terraform destroy` et confirmez avec `yes`. Vérifiez ensuite dans la console AWS que les ressources du TP ont disparu. `destroy` supprime les ressources de l'état Terraform courant : utilisez-le uniquement si cet état correspond bien à votre environnement de TP.

L'EC2 et surtout l'Application Load Balancer peuvent engendrer des frais pendant leur fonctionnement. Détruisez-les après la démonstration. L'état Terraform local (`terraform.tfstate`) contient des informations sur l'infrastructure : il est ignoré par Git et ne doit pas être partagé publiquement.

## Organisation du code

- `versions.tf` : version Terraform, fournisseur AWS et région.
- `main.tf` : réseau, règles de sécurité, serveur Ubuntu/Nginx et ressources optionnelles du load balancer.
- `variables.tf` : paramètres que vous pouvez adapter.
- `outputs.tf` : identifiants et URL utiles après la création.
- `terraform.tfvars.example` : exemple de paramètres sans identifiants secrets.

## Travail à deux

Vous pouvez réaliser ensemble les étapes 1 à 11 en expliquant chaque ressource dans `main.tf`. Pour l'étape 12, votre ami peut prendre en charge l'ajout du load balancer, la lecture du plan et la documentation de sa partie. Utilisez une branche Git par personne, puis relisez les changements avant de les intégrer.

Le fichier d'état par défaut reste local à chaque clone. Pour une démonstration en groupe, une seule personne doit exécuter `apply` et `destroy` depuis une copie donnée. Ne partagez pas deux exécutions simultanées avec des états locaux différents : elles ne se coordonnent pas.

## Limites pédagogiques

Cette version privilégie la lisibilité. Le serveur est exposé dans un sous-réseau public, l'application web est un simple Nginx, et aucun NAT, bastion, HTTPS, autoscaling, stockage distant d'état ou pipeline CI n'est configuré. Ces sujets peuvent faire l'objet d'améliorations après validation du TP de base.
