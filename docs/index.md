# 🐋 WHANOS - DevOps Automation Platform

> Déployez (presque) n’importe quelle application en un clic.

## 🚀 Objectif

Le projet **WHANOS** vise à créer une infrastructure capable de :
- détecter automatiquement le langage d’une application ;
- la containeriser via **Docker** ;
- la publier sur **Azure Container Registry (ACR)** ;
- et la déployer automatiquement sur **Azure Kubernetes Service (AKS)**.

Cette infrastructure combine les 4 piliers du DevOps :

| Pierre | Technologie | Fonction |
|--------|--------------|-----------|
| 🧱 Containerisation | Docker | Crée les images |
| ⚙️ Automatisation | Jenkins | Gère les pipelines CI/CD |
| ☸️ Orchestration | Kubernetes (AKS) | Déploie les containers |
| 🧩 Configuration | Terraform | Déploie l’infrastructure |

---

## 🗺️ Architecture Globale

![Architecture WHANOS](images/architecture.png)

---

## 📦 Technologies utilisées

- **Terraform** pour l’infrastructure as code  
- **Azure** (Resource Group, ACR, AKS, Key Vault, VM)  
- **Jenkins** pour le CI/CD  
- **Docker** pour la containerisation  
- **Kubernetes** pour l’orchestration  
