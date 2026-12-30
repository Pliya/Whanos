# Guide pour créer un repository compatible WHANOS

Pour que vos projets soient correctement déployés sur la plateforme WHANOS, il est important de suivre certaines règles et conventions. Ce guide explique comment structurer votre repository et configurer les fichiers nécessaires.

---

## 1. Structure du repository

Un repository WHANOS doit contenir les fichiers ou dossiers principaux suivants, selon le langage utilisé :

| Langage       | Fichier clé ou dossier | Exemple |
|---------------|---------------------|---------|
| C             | Makefile            | `Makefile` à la racine |
| C++           | Makefile            | `Makefile` à la racine |
| Java          | pom.xml             | `app/pom.xml` |
| JavaScript    | package.json        | `package.json` |
| Python        | requirements.txt    | `requirements.txt` |
| Befunge       | main.bf             | `main.bf` ou `app/main.bf` |
| Go            | main.go             | `app/main.go` |

> ⚠️ Le repository doit correspondre **à un seul langage**. Si plusieurs fichiers de langages différents sont détectés, le build échouera.

---

## 2. Dockerfile

Chaque projet doit inclure un **Dockerfile** à la racine du repository si vous voulez un build personnalisé. Sinon, WHANOS utilisera les Dockerfiles standards présents sur le serveur Jenkins pour chaque langage.

### Exemple minimal de Dockerfile :
```dockerfile
FROM python:3.11-slim
WORKDIR /app
COPY . .
RUN pip install -r requirements.txt
CMD ["python", "app.py"]
```

---

## 3. Fichier `whanos.yml`

Le fichier `whanos.yml` permet de définir le comportement du déploiement sur AKS. Il doit se trouver à la racine du projet.

### Exemple :
```yaml
deployment:
  replicas: 2
  resources:
    requests:
      memory: "128Mi"
      cpu: "250m"
    limits:
      memory: "512Mi"
      cpu: "500m"
  ports:
    - 80
    - 5000
```

- **replicas** : nombre de pods à créer.
- **resources** : limites et requêtes CPU/mémoire.
- **ports** : ports à exposer via le service Kubernetes.

> Si `whanos.yml` est absent, le projet sera seulement buildé mais **non déployé**.

---

## 4. Bonnes pratiques

1. **Nom du projet** : utilisez des noms courts, sans espaces, et en minuscules.
2. **Git** : assurez-vous que le repository est accessible depuis Jenkins pour le job `Link Project`.
3. **Tests** : inclure des tests unitaires pour chaque langage lorsque possible.
4. **Docker** : privilégiez des images légères et optimisées pour réduire le temps de build.
5. **Ports** : ne pas exposer plus de ports que nécessaire.
6. **Branch principale** : utiliser `main` ou `master` pour que Jenkins puisse pull automatiquement.

---

En suivant ces instructions, votre repository sera entièrement compatible avec WHANOS et pourra être buildé et déployé automatiquement sur AKS via Jenkins.
