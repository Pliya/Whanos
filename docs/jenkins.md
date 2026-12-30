# Jenkins dans WHANOS

Dans WHANOS, Jenkins est déployé automatiquement sur une **VM Azure** grâce à Terraform. Il n’est pas nécessaire de lancer Docker ou Docker Compose manuellement.

## Accès à Jenkins

Après le déploiement par Terraform, Jenkins est accessible via un lien fourni :
```
<URL_JENKINS>
```
Se connecter en tant qu’administrateur pour accéder à l’interface.

---

## Seed Job

Le **Seed Job** est le job initial à exécuter pour configurer Jenkins et générer les jobs automatisés.  
1. Connectez-vous à Jenkins via le lien fourni.
2. Lancer le Seed Job.
3. Vérifier que tous les jobs sont créés automatiquement (Build All Images, Build Image individuelle, Link Project…).

> ⚠️ Le Seed Job doit être lancé **avant tout autre job**.

---

## Jobs principaux

### 1. Build All Images
- Construit toutes les images de base et standalone pour tous les langages supportés par WHANOS.
- À lancer depuis Jenkins via l’interface web.

### 2. Build Image individuelle
- Permet de construire l’image d’un langage spécifique.
- Paramètres possibles : `LANGUAGE=python` ou `LANGUAGE=java`.

### 3. Link Project
- Pull un repository GitHub/GitLab.
- Build l’image correspondante.
- Déploie automatiquement l’application sur WHANOS.
- À lancer depuis Jenkins via l’interface web en renseignant l’URL du repository.

---

## Bonnes pratiques

- Vérifier les logs Jenkins pour diagnostiquer les échecs de build ou de déploiement.
- Toujours lancer le Seed Job après une mise à jour de Jenkins ou des jobs.
- Utiliser les fonctionnalités Jenkins pour monitorer les builds et déploiements.
