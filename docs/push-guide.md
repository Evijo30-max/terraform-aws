# Guide Git et GitHub pour le TP

Ce guide explique comment enregistrer et envoyer vos modifications sur GitHub proprement, en partant de l'état réel du dépôt (un premier commit `d5c3f70` existe déjà sur `main` et `origin/main`).

> [!IMPORTANT]
> - Ne réécrivez pas l'historique existant (pas de `git reset --hard`, pas de `git commit --amend` sur le commit initial, pas de `git push --force`).
> - N'utilisez jamais `git add .` à l'aveugle : ajoutez uniquement les fichiers prévus pour chaque changement logique.
> - Une seule personne doit exécuter `terraform apply` ou `terraform destroy` à la fois tant que l'état Terraform reste local.

---

## 1. Comprendre les 3 étapes Git

1. **`git status --short --branch`** : affiche la branche courante, les fichiers modifiés, et les fichiers non suivis. C'est toujours votre premier réflexe avant de toucher à Git.
2. **Staging (`git add <fichiers>`)** : prépare une liste précise de fichiers pour le prochain commit.
3. **Commit (`git commit -m "..."`)** : enregistre ces fichiers localement dans l'historique avec un message clair.
4. **Push (`git push`)** : envoie vos commits locaux vers GitHub (`origin`).

---

## 2. Ce qui doit être versionné vs ignoré

- **À commiter** : `.gitignore`, `.terraform.lock.hcl`, `versions.tf`, `variables.tf`, `main.tf`, `outputs.tf`, `terraform.tfvars.example`, `README.md`, `docs/*.md`, `collaboration/prompts/*.md`.
- **À NE JAMAIS commiter** (déjà bloqués par `.gitignore`) : `.terraform/`, `terraform.tfstate`, `terraform.tfstate.backup`, votre vrai `terraform.tfvars`, tout secret ou identifiant AWS.

---

## 3. Exemple de commits logiques pour les changements actuels

Commencez par vérifier l'état du dépôt :

```powershell
git status --short --branch
```

### Lot 1 — Améliorations Terraform (`variables.tf` et `main.tf`)

```powershell
git add variables.tf main.tf
git diff --cached --stat
git commit -m "Ajoute les validations de variables et la table de routage privee"
```

### Lot 2 — Documentation du TP (`README.md` et `docs/`)

```powershell
git add README.md docs/architecture.md docs/glossary.md docs/deployment-runbook.md docs/costs-and-safety.md docs/push-guide.md
git diff --cached --stat
git commit -m "Complete la documentation francophone du TP et le guide de deploiement"
```

### Lot 3 — Prompts de collaboration (`collaboration/prompts/`)

```powershell
git add collaboration/prompts/01-architecture-review.md collaboration/prompts/02-beginner-glossary.md collaboration/prompts/03-deployment-checklist.md collaboration/prompts/04-troubleshooting-and-security.md
git diff --cached --stat
git commit -m "Ajoute les quatre prompts de collaboration pour la documentation"
```

### Envoyer sur `main`

```powershell
git push origin main
```

---

## 4. Workflow pour un coéquipier (branche dédiée + Pull Request)

Lorsqu'un coéquipier travaille sur une tâche documentaire (par exemple avec un des fichiers dans `collaboration/prompts/`) :

1. **Mettre à jour `main` et créer une branche dédiée** :
   ```powershell
   git checkout main
   git pull origin main
   git checkout -b docs/nom-de-la-tache
   ```
2. **Vérifier son identité Git locale** (pour que le commit lui appartienne) :
   ```powershell
   git config user.name
   git config user.email
   ```
   Si besoin, le coéquipier configure son propre nom et l'e-mail lié à son compte GitHub dans ce dépôt :
   ```powershell
   git config --local user.name "Prenom Nom"
   git config --local user.email "email-github@exemple.com"
   ```
3. **Ajouter uniquement le fichier modifié, vérifier, puis commiter** :
   ```powershell
   git status --short --branch
   git add docs/fichier-modifie.md
   git diff --cached --name-only
   git commit -m "Ameliore la section documentation assignee"
   ```
4. **Pousser la branche et ouvrir une Pull Request sur GitHub** :
   ```powershell
   git push -u origin docs/nom-de-la-tache
   ```
   Ensuite, sur GitHub, ouvrez une *Pull Request* de cette branche vers `main` pour relecture avant fusion.

---

## 5. En cas d'échec de `git push` (« Connection was reset »)

- **Erreur réseau / pare-feu** (`Connection was reset`, `timed out`) : vérifiez votre connexion Internet, un éventuel VPN/proxy d'école ou d'entreprise, puis réessayez une fois le réseau stable.
- **Erreur d'authentification** (`Authentication failed`, `Permission denied`) : vérifiez que vous êtes bien connecté à GitHub via Git Credential Manager ou SSH, et que vous avez les droits d'écriture sur ce dépôt privé. Ne collez jamais de mot de passe ou de jeton (PAT) dans une discussion.
