# Images Docker Whanos

## Introduction
    Le projet Whanos repose sur une infrastructure DevOps automatisée permettant de déployer des applications à partir d’un simple push Git. 
    Au cœur de ce système se trouvent les **images Docker Whanos**, qui encapsulent les environnements d’exécution pour les langages supportés.

## Types d’Images Whanos
    Pour chaque langage supporté (**C, Java, JavaScript, Python, Befunge, Go, C++**), Whanos définit deux types d’images Docker 
    indispensables au fonctionnement de l’infrastructure :

**Image Standalone**
    Les images standalones sont conçues pour les applications simples qui ne nécessitent aucune configuration personnalisée.
    Caractéristiques :
        - L’application est copiée et préparée directement dans l’image.
        - Le dépôt de l’utilisateur **ne contient pas de Dockerfile**.
        - L’image est auto-suffisante et prête à exécuter l’application immédiatement.
    exemple:
        
        # python/dockerfile.standolone

        FROM python:3.12-slim
        SHELL ["/bin/bash", "-c"]
        WORKDIR /app
        COPY requirements.txt .
        RUN pip install --no-cache-dir -r requirements.txt
        COPY app/ .
        CMD ["python", "-m", "app"]


        # Explication
    
        Ce Dockerfile est utilisé par une application Python qui s’appuie sur une image officielle légère (`python:3.12-slim`).
        - `SHELL ["/bin/bash", "-c"]` : Définit Bash comme shell par défaut, utile pour les scripts complexes.
        - `WORKDIR /app` : Définit le répertoire de travail dans le conteneur.
        - `COPY requirements.txt .` : Copie le fichier des dépendances dans le conteneur.
        - `RUN pip install ...` : Installe les bibliothèques Python nécessaires à l’application.
        - `COPY app/ .` : Copie le dossier contenant le code source de l’application.
        - `CMD ["python", "-m", "app"]` : Lance l’application en tant que module Python.

        Ce Dockerfile est **autonome** : il ne dépend pas d’une image de base Whanos. 
        Il est utile pour les cas où l’on veut un contrôle total sur la construction de l’image.
---

**Image Base**
    Les images de base sont des `environnements préconfigurés` pour chaque langage. Elles servent de `point de départ` dans un Dockerfile 
    personnalisé fourni par le développeur.
    Caractéristiques :
        - L’image **ne contient pas de code applicatif**.
        - Elle prépare l’environnement d’exécution (dépendances, structure, configuration).
        - Ces images sont construites avec la commande suivante : docker build -t whanos-<langage> - < Dockerfile.base
    exemple:

        # python/dockerfile.base
        FROM python:3.12-slim
        SHELL ["/bin/bash", "-c"]
        ONBUILD WORKDIR /app
        ONBUILD COPY requirements.txt .
        ONBUILD RUN pip install --no-cache-dir -r requirements.txt
        ONBUILD COPY app/ .
        ONBUILD CMD ["python", "-m", "app"]

        - `FROM python:3.12-slim` : Utilise une image légère de Python 3.12 comme base.
        - `SHELL ["/bin/bash", "-c"]` : Définit Bash comme shell (mandatory dans le projet).
        - `ONBUILD WORKDIR /app` : Crée un dossier de travail `/app` dans les images dérivées.
        - `ONBUILD COPY requirements.txt .` : Copie le fichier des dépendances Python dans `/app`.
        - `ONBUILD RUN pip install ...` : Installe les dépendances listées dans `requirements.txt`.
        - `ONBUILD COPY app/ .` : Copie le dossier `app/` de l’application dans `/app`.
        - `ONBUILD CMD ["python", "-m", "app"]` : Définit la commande par défaut pour exécuter l’application via le module `app`.
        Ces instructions seront automatiquement exécutées lorsqu’un développeur utilisera cette image comme base dans son propre Dockerfile 

        # Utilité de ONBUILD dans les bases de Whanos

       Dans le projet Whanos, l’instruction ONBUILD joue un rôle essentiel pour assurer la modularité et la réutilisabilité des images de base. Ces images sont conçues pour être génériques : elles ne contiennent aucun code applicatif, mais préparent un environnement d’exécution standardisé (langage, dépendances, structure). Comme chaque application injecte son propre code via un Dockerfile personnalisé, ONBUILD permet de pré-enregistrer des instructions (comme copier les fichiers, installer les dépendances, ou définir la commande de lancement) qui seront automatiquement exécutées lorsque l’image de base sera utilisée comme fondation. Cela garantit une intégration fluide, une standardisation des pratiques entre projets, et une expérience simplifiée pour les développeurs, qui n’ont plus à répéter manuellement ces étapes dans chaque Dockerfile.