# ☁️ Déploiement de l'Infrastructure Azure avec Terraform

> **Projet WHANOS** - Automatisation complète de l'infrastructure cloud avec Infrastructure as Code (IaC)

---

## 📋 Vue d'ensemble

Ce document détaille la mise en place de l'infrastructure **WHANOS** sur **Microsoft Azure**, en utilisant **Terraform** comme outil d'Infrastructure as Code. Cette approche remplace Ansible pour automatiser le déploiement des ressources cloud de manière déclarative et reproductible.

### 🎯 Objectifs

Déployer une infrastructure complète et scalable composée de :

| Composant | Description | Usage |
|-----------|-------------|-------|
| **Azure Container Registry (ACR)** | Registre Docker privé | Hébergement des images d'application |
| **Azure Kubernetes Service (AKS)** | Cluster Kubernetes managé | Orchestration des conteneurs |
| **Machine Virtuelle Linux** | VM Ubuntu | Hébergement de Jenkins CI/CD |
| **Azure Key Vault** | Coffre-fort de secrets | Stockage sécurisé des clés SSH |
| **Virtual Network** | Réseau virtuel isolé | Connectivité inter-ressources |
| **Backend Terraform** | Storage distant sécurisé | Gestion de l'état Terraform |

---

## 🚀 Préparation de l'Environnement

### Prérequis

- Compte Azure actif avec souscription
- Droits de création de Service Principal
- Azure CLI installé localement
- Terraform >= 1.0

### Installation d'Azure CLI

**Sur Ubuntu/Debian :**
```bash
curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash
```

**Vérification de l'installation :**
```bash
az --version
```

### Authentification Azure

**Connexion interactive :**
```bash
az login
```

**Sélection de la souscription :**
```bash
az account set --subscription "<SUBSCRIPTION_ID>"
```

**Vérification :**
```bash
az account show --output table
```

### Création du Service Principal

Le Service Principal permet à Terraform de s'authentifier et de gérer les ressources Azure.
```bash
az ad sp create-for-rbac \
  --role="Contributor" \
  --scopes="/subscriptions/<SUBSCRIPTION_ID>" \
  --name="terraform-sp"
```

**Exemple de sortie :**
```json
{
  "appId": "b9f36edf-0efb-416a-acb7-3035198f66ae",
  "password": "z6-8Q~QMicrDCuj53NLUsBAyveShIZQxIHhXXdbp",
  "tenant": "901cb4ca-b862-4029-9306-e5cd0f6d9f86"
}
```

> ⚠️ **Important** : Conservez précieusement ces informations, elles ne seront plus accessibles après cette étape.

### Configuration des Variables d'Environnement

Exportez les credentials pour permettre à Terraform de s'authentifier automatiquement :
```bash
export ARM_CLIENT_ID="<appId>"
export ARM_CLIENT_SECRET="<password>"
export ARM_SUBSCRIPTION_ID="<SUBSCRIPTION_ID>"
export ARM_TENANT_ID="<tenant>"
```

**Pour une configuration permanente, ajoutez ces lignes à votre `~/.bashrc` ou `~/.zshrc` :**
```bash
echo 'export ARM_CLIENT_ID="<appId>"' >> ~/.bashrc
echo 'export ARM_CLIENT_SECRET="<password>"' >> ~/.bashrc
echo 'export ARM_SUBSCRIPTION_ID="<SUBSCRIPTION_ID>"' >> ~/.bashrc
echo 'export ARM_TENANT_ID="<tenant>"' >> ~/.bashrc
source ~/.bashrc
```

---

## 📁 Structure du Projet Terraform

Organisation recommandée pour une maintenabilité optimale :
```
terraform/
├── main.tf                 # Configuration principale des ressources
├── variables.tf            # Définition des variables d'entrée
├── outputs.tf              # Valeurs de sortie (IPs, URLs, etc.)
├── providers.tf            # Configuration des providers Azure
├── backend.tf              # Configuration du backend distant
├── environments/
│   ├── dev.tfvars         # Variables pour l'environnement de développement
│   ├── staging.tfvars     # Variables pour l'environnement de staging
│   └── prod.tfvars        # Variables pour l'environnement de production
├── modules/               # Modules réutilisables (optionnel)
│   ├── networking/
│   ├── aks/
│   └── acr/
└── README.md              # Documentation du projet
```

---

## 🗄️ Configuration du Backend Distant

Le backend distant permet de :
- **Centraliser** l'état Terraform dans Azure Storage
- **Sécuriser** l'état avec encryption
- **Collaborer** en équipe avec verrouillage des états
- **Versionner** les changements d'infrastructure

### Étape 1 : Création du Resource Group
```bash
az group create \
  --name terraform-backend-rg \
  --location francecentral
```

### Étape 2 : Création du Storage Account
```bash
az storage account create \
  --name whanosstate1234 \
  --resource-group terraform-backend-rg \
  --location francecentral \
  --sku Standard_LRS \
  --encryption-services blob \
  --min-tls-version TLS1_2
```

> 💡 **Note** : Le nom du Storage Account doit être unique globalement sur Azure (3-24 caractères alphanumériques en minuscules).

### Étape 3 : Création du Container
```bash
az storage container create \
  --name tfstate \
  --account-name whanosstate1234 \
  --auth-mode login
```

### Étape 4 : Récupération de la Clé d'Accès
```bash
az storage account keys list \
  --resource-group terraform-backend-rg \
  --account-name whanosstate1234 \
  --query "[0].value" \
  --output tsv
```

**Stockez cette clé de manière sécurisée !**

### Étape 5 : Configuration dans Terraform

**Ajoutez dans `main.tf` :**
```hcl
terraform {
  backend "azurerm" {
    resource_group_name  = "terraform-backend-rg"
    storage_account_name = "whanosstate1234"
    container_name       = "tfstate"
    key                  = "whanos.terraform.tfstate"
  }
}
```

### Étape 6 : Initialisation du Backend
```bash
terraform init \
  -backend-config="access_key=$(az storage account keys list \
    --resource-group terraform-backend-rg \
    --account-name whanosstate1234 \
    --query '[0].value' -o tsv)"
```

**Ou pour reconfigurer un backend existant :**
```bash
terraform init -reconfigure \
  -backend-config="resource_group_name=terraform-backend-rg" \
  -backend-config="storage_account_name=whanosstate1234" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=whanos.terraform.tfstate" \
  -backend-config="access_key=<CLE_AZURE>"
```

---

## 🔧 Déploiement de l'Infrastructure

### Workflow de Déploiement
```mermaid
graph LR
    A[terraform init] --> B[terraform validate]
    B --> C[terraform plan]
    C --> D[terraform apply]
    D --> E[terraform output]
```

### Étapes Détaillées

#### 1. Initialisation de Terraform
```bash
terraform init
```

**Cette commande :**
- Télécharge les providers nécessaires (Azure)
- Configure le backend distant
- Initialise les modules

#### 2. Validation de la Syntaxe
```bash
terraform validate
```

**Vérifie :**
- La syntaxe HCL
- Les références entre ressources
- La cohérence des configurations

#### 3. Prévisualisation du Plan
```bash
terraform plan -var-file="environments/dev.tfvars"
```

**Affiche :**
- Les ressources qui seront créées (➕)
- Les ressources qui seront modifiées (🔄)
- Les ressources qui seront détruites (➖)

#### 4. Application de la Configuration

**Pour l'environnement de développement :**
```bash
terraform apply -var-file="environments/dev.tfvars"
```

**Pour l'environnement de production (avec confirmation explicite) :**
```bash
terraform apply -var-file="environments/prod.tfvars" -auto-approve
```

> ⚠️ **Attention** : L'option `-auto-approve` doit être utilisée avec précaution, surtout en production.

#### 5. Affichage des Sorties
```bash
terraform output
```

**Sortie spécifique :**
```bash
terraform output jenkins_public_ip
terraform output aks_cluster_name
```

**Export en JSON :**
```bash
terraform output -json > infrastructure_outputs.json
```

### Gestion des Environnements

**Exemple de fichier `dev.tfvars` :**
```hcl
environment         = "dev"
location            = "francecentral"
vm_size             = "Standard_B2s"
aks_node_count      = 2
aks_enable_autoscaling = true
```

**Exemple de fichier `prod.tfvars` :**
```hcl
environment         = "prod"
location            = "francecentral"
vm_size             = "Standard_D4s_v3"
aks_node_count      = 3
aks_enable_autoscaling = true
aks_max_node_count  = 10
```

---

## 🔐 Key Vault et Gestion des Secrets

### Génération de la Paire de Clés SSH
```bash
ssh-keygen -t rsa -b 4096 -C "whanos-vm" -f ~/.ssh/whanos_rsa
```

**Afficher la clé publique :**
```bash
cat ~/.ssh/whanos_rsa.pub
```

### Création du Key Vault
```bash
az keyvault create \
  --name whanos-kv \
  --resource-group whanos-rg \
  --location francecentral \
  --enable-rbac-authorization false \
  --enabled-for-deployment true \
  --enabled-for-template-deployment true
```

### Ajout de la Clé SSH comme Secret
```bash
az keyvault secret set \
  --vault-name whanos-kv \
  --name "ssh-public-key" \
  --value "$(cat ~/.ssh/whanos_rsa.pub)"
```

### Résolution de l'Erreur `ForbiddenByRbac`

Si vous rencontrez une erreur de permissions :

#### 1. Récupérer votre Object ID
```bash
OBJECT_ID=$(az ad signed-in-user show --query id -o tsv)
echo $OBJECT_ID
```

#### 2. Attribuer le Rôle Nécessaire
```bash
az role assignment create \
  --role "Key Vault Secrets Officer" \
  --assignee $OBJECT_ID \
  --scope $(az keyvault show --name whanos-kv --query id -o tsv)
```

#### 3. Vérifier les Permissions
```bash
az role assignment list \
  --scope $(az keyvault show --name whanos-kv --query id -o tsv) \
  --output table
```

### Récupération d'un Secret depuis Terraform

**Dans votre configuration Terraform :**
```hcl
data "azurerm_key_vault" "main" {
  name                = "whanos-kv"
  resource_group_name = "whanos-rg"
}

data "azurerm_key_vault_secret" "ssh_key" {
  name         = "ssh-public-key"
  key_vault_id = data.azurerm_key_vault.main.id
}

resource "azurerm_linux_virtual_machine" "jenkins" {
  # ...
  admin_ssh_key {
    username   = "whanosadmin"
    public_key = data.azurerm_key_vault_secret.ssh_key.value
  }
}
```

---

## 🏗️ Ressources Déployées

### Vue d'Ensemble de l'Infrastructure

| Ressource | Type Azure | Nom | Rôle | Configuration |
|-----------|------------|-----|------|---------------|
| **Resource Group** | `azurerm_resource_group` | `whanos-rg` | Conteneur de ressources | France Central |
| **Virtual Network** | `azurerm_virtual_network` | `whanos-vnet` | Réseau privé isolé | CIDR: 10.0.0.0/16 |
| **Subnet** | `azurerm_subnet` | `aks-subnet` | Sous-réseau AKS/VM | CIDR: 10.0.1.0/24 |
| **Container Registry** | `azurerm_container_registry` | `whanosacr123` | Registre Docker privé | SKU: Standard |
| **Kubernetes Cluster** | `azurerm_kubernetes_cluster` | `whanos-aks` | Orchestration K8s | 2-10 nœuds (autoscaling) |
| **Linux VM** | `azurerm_linux_virtual_machine` | `jenkins-vm` | Serveur Jenkins CI/CD | Ubuntu 22.04 LTS |
| **Public IP** | `azurerm_public_ip` | `jenkins-pip` | IP publique Jenkins | Static |
| **Network Interface** | `azurerm_network_interface` | `jenkins-nic` | Interface réseau VM | Attachée au subnet |
| **Key Vault** | `azurerm_key_vault` | `whanos-kv` | Stockage secrets | RBAC activé |

### Architecture Réseau
```
┌─────────────────────────────────────────────────────────┐
│              Azure Resource Group (whanos-rg)           │
│                                                         │
│  ┌───────────────────────────────────────────────────┐ │
│  │  Virtual Network (whanos-vnet) - 10.0.0.0/16     │ │
│  │                                                   │ │
│  │  ┌────────────────────────────────────────────┐  │ │
│  │  │  Subnet (aks-subnet) - 10.0.1.0/24        │  │ │
│  │  │                                            │  │ │
│  │  │  ┌──────────────┐    ┌─────────────────┐  │  │ │
│  │  │  │  Jenkins VM  │    │  AKS Cluster    │  │  │ │
│  │  │  │  (CI/CD)     │    │  (2-10 nodes)   │  │  │ │
│  │  │  └──────┬───────┘    └────────┬────────┘  │  │ │
│  │  │         │                     │           │  │ │
│  │  └─────────┼─────────────────────┼───────────┘  │ │
│  │            │                     │              │ │
│  └────────────┼─────────────────────┼──────────────┘ │
│               │                     │                │
│        ┌──────▼──────┐       ┌──────▼──────┐         │
│        │  Public IP  │       │     ACR     │         │
│        │  (Static)   │       │  (whanosacr)│         │
│        └─────────────┘       └─────────────┘         │
│                                                       │
│               ┌──────────────────┐                   │
│               │    Key Vault     │                   │
│               │   (Secrets)      │                   │
│               └──────────────────┘                   │
└───────────────────────────────────────────────────────┘
```

---

## 🔌 Connexion et Tests Post-Déploiement

### Récupération des Informations de Connexion
```bash
# Afficher toutes les sorties
terraform output

# Récupérer l'IP Jenkins
JENKINS_IP=$(terraform output -raw jenkins_public_ip)
echo "Jenkins accessible à : http://$JENKINS_IP:8080"
```

### Connexion à la VM Jenkins
```bash
# Via SSH avec la clé privée
ssh -i ~/.ssh/whanos_rsa whanosadmin@$JENKINS_IP

# Vérifier le statut de Jenkins
sudo systemctl status jenkins
```

### Configuration du Cluster AKS

#### Téléchargement des Credentials
```bash
az aks get-credentials \
  --resource-group whanos-rg \
  --name whanos-aks \
  --overwrite-existing
```

#### Vérification du Cluster
```bash
# Lister les nœuds
kubectl get nodes -o wide

# Vérifier les namespaces
kubectl get namespaces

# Informations sur le cluster
kubectl cluster-info
```

#### Déploiement de Test
```bash
# Créer un déploiement Nginx de test
kubectl create deployment nginx-test --image=nginx:latest

# Exposer le déploiement
kubectl expose deployment nginx-test --type=LoadBalancer --port=80

# Vérifier le service
kubectl get services
```

### Test de l'Azure Container Registry

#### Authentification ACR
```bash
# Via Azure CLI
az acr login --name whanosacr123

# Vérifier l'authentification
az acr repository list --name whanosacr123
```

#### Push d'une Image de Test
```bash
# Tag d'une image locale
docker tag nginx:latest whanosacr123.azurecr.io/nginx:v1.0

# Push vers ACR
docker push whanosacr123.azurecr.io/nginx:v1.0

# Lister les images
az acr repository list --name whanosacr123 --output table
az acr repository show-tags --name whanosacr123 --repository nginx
```

#### Configuration de l'Intégration AKS ↔ ACR
```bash
# Attacher ACR au cluster AKS
az aks update \
  --resource-group whanos-rg \
  --name whanos-aks \
  --attach-acr whanosacr123

# Vérifier l'attachement
az aks show \
  --resource-group whanos-rg \
  --name whanos-aks \
  --query "servicePrincipalProfile.clientId" -o tsv
```

---

## 📖 Commandes Terraform Essentielles

### Gestion de l'État

| Commande | Description | Exemple d'Usage |
|----------|-------------|-----------------|
| `terraform show` | Affiche l'état actuel détaillé | `terraform show` |
| `terraform state list` | Liste toutes les ressources suivies | `terraform state list` |
| `terraform state show <resource>` | Affiche les détails d'une ressource | `terraform state show azurerm_kubernetes_cluster.main` |
| `terraform state pull` | Récupère l'état distant | `terraform state pull > backup.tfstate` |
| `terraform state push` | Envoie l'état local vers le backend | `terraform state push backup.tfstate` |
| `terraform state rm <resource>` | Retire une ressource du state | `terraform state rm azurerm_public_ip.jenkins` |
| `terraform state mv <src> <dst>` | Renomme une ressource dans le state | `terraform state mv azurerm_vm.oldazurerm_vm.new`|
|`terraform taint azurerm_linux_virtual_machine.jenkins` | Marque la VM comme à "recréer" |

### Import de Ressources Existantes
```bash
# Importer une ressource Azure existante
terraform import azurerm_resource_group.main /subscriptions/<SUBSCRIPTION_ID>/resourceGroups/whanos-rg

# Importer un AKS existant
terraform import azurerm_kubernetes_cluster.main /subscriptions/<SUBSCRIPTION_ID>/resourceGroups/whanos-rg/providers/Microsoft.ContainerService/managedClusters/whanos-aks
```

### Gestion des Workspaces (Environnements)
```bash
# Lister les workspaces
terraform workspace list

# Créer un nouveau workspace
terraform workspace new production

# Basculer vers un workspace
terraform workspace select dev

# Supprimer un workspace
terraform workspace delete staging
```

### Débogage et Logs
```bash
# Activer les logs détaillés
export TF_LOG=DEBUG
export TF_LOG_PATH=./terraform.log

# Désactiver les logs
unset TF_LOG
unset TF_LOG_PATH

# Format de sortie JSON
terraform show -json | jq '.'
```

### Optimisation et Maintenance
```bash
# Rafraîchir l'état sans modification
terraform refresh

# Nettoyer les providers non utilisés
terraform providers lock

# Vérifier la dérive de configuration
terraform plan -detailed-exitcode

# Formater automatiquement le code
terraform fmt -recursive

# Générer un graphe de dépendances
terraform graph | dot -Tpng > graph.png
```

---

## 🛡️ Bonnes Pratiques et Sécurité

### Gestion des Secrets

- ✅ **Utiliser Azure Key Vault** pour tous les secrets sensibles
- ✅ **Ne jamais committer** de credentials dans Git
- ✅ **Utiliser des variables d'environnement** pour les authentifications
- ✅ **Activer le chiffrement** sur le backend Storage
- ❌ **Éviter** les valeurs en dur dans les fichiers `.tf`

### Fichier `.gitignore` Recommandé
```gitignore
# Local .terraform directories
**/.terraform/*

# .tfstate files
*.tfstate
*.tfstate.*

# Crash log files
crash.log
crash.*.log

# Exclude all .tfvars files
*.tfvars
*.tfvars.json

# Ignore override files
override.tf
override.tf.json
*_override.tf
*_override.tf.json

# Ignore CLI configuration files
.terraformrc
terraform.rc

# Ignore sensitive files
*.pem
*.key
*.pub
```

### Gestion des Coûts
```bash
# Supprimer les ressources inutilisées
terraform destroy -target=azurerm_kubernetes_cluster.main

# Arrêter la VM Jenkins en dehors des heures de travail
az vm deallocate --resource-group whanos-rg --name jenkins-vm

# Redémarrer la VM
az vm start --resource-group whanos-rg --name jenkins-vm
```

### Monitoring et Alertes
```bash
# Activer Azure Monitor pour AKS
az aks enable-addons \
  --resource-group whanos-rg \
  --name whanos-aks \
  --addons monitoring

# Vérifier les métriques
az monitor metrics list \
  --resource $(az aks show -g whanos-rg -n whanos-aks --query id -o tsv) \
  --metric CPUUsagePercentage
```

---

## Configuration des Credentials dans Jenkins

### Vue d'Ensemble

Jenkins nécessite plusieurs credentials pour fonctionner correctement avec Azure et les dépôts Git :

| Credential ID | Type | Usage | Source |
|---------------|------|-------|--------|
| `acr-credentials` | Username/Password | Connexion à Azure Container Registry | ACR Admin |
| `azure-client-id` | Secret text | Service Principal Client ID | ARM_CLIENT_ID |
| `azure-client-secret` | Secret text | Service Principal Secret | ARM_CLIENT_SECRET |
| `azure-tenant-id` | Secret text | Azure Tenant ID | ARM_TENANT_ID |
| `azure-subscription-id` | Secret text | Azure Subscription ID | ARM_SUBSCRIPTION_ID |
| `git-credentials-id` | Username/Password | Accès Git HTTPS | GitHub PAT |
| `git-ssh-credentials-id` | SSH Username with private key | Accès Git SSH | Clé SSH générée |

### Méthode 1 : Configuration Automatique via `.env`

#### Étape 1 : Récupérer les Credentials ACR

```bash
# Récupérer les credentials admin de l'ACR
az acr credential show --name whanosacr123

# Exemple de sortie :
{
  "passwords": [
    {
      "name": "password",
      "value": "CwcVFevcLUouubNPToU4fLOGDyoTIDUD3BD9L0LjHL+ACRCWn5QL"
    }
  ],
  "username": "whanosacr123"
}
```

#### Étape 2 : Créer le Fichier `.env`

Créez le fichier `whanos-jenkins/.env` avec les valeurs suivantes :

```bash
cd whanos-jenkins

# Créer le fichier .env
cat > .env <<EOF
# Jenkins Admin
JENKINS_ADMIN_ID=admin
JENKINS_ADMIN_PASSWORD=admin123

# Azure Container Registry
ACR_USER=whanosacr123
ACR_PASS=CwcVFevcLUouubNPToU4fLOGDyoTIDUD3BD9L0LjHL+ACRCWn5QL

# Azure Service Principal
AZURE_CLIENT_ID=<votre_client_id>
AZURE_CLIENT_SECRET=<votre_client_secret>
AZURE_TENANT_ID=<votre_tenant_id>
AZURE_SUBSCRIPTION_ID=<votre_subscription_id>

# Jenkins Configuration
IMAGE_REGISTRY=whanosregistry.azurecr.io
JAVA_OPTS=-Djenkins.install.runSetupWizard=false
EOF
```

> ⚠️ **Important** : Le fichier `.env` est dans `.gitignore` et ne sera pas commité (sécurité).

#### Étape 3 : Copier le Fichier sur la VM

Le fichier `.env` est automatiquement copié sur la VM lors de `terraform apply` grâce au provisioner `file`.

Si vous modifiez le `.env` après le déploiement :

```bash
# Sur votre machine locale
cd terraform
terraform apply

# Ou copier manuellement via SCP
scp -i ~/.ssh/id_rsa whanos-jenkins/.env whanosadmin@<IP_JENKINS>:~/jenkins/.env
```

#### Étape 4 : Redémarrer Jenkins

```bash
# SSH sur la VM
ssh whanosadmin@<IP_JENKINS>

# Redémarrer Jenkins pour charger les nouvelles variables
cd ~/jenkins
sudo docker-compose down
sudo docker-compose up -d

# Attendre le redémarrage (30-60 secondes)
sleep 60
```

### Méthode 2 : Configuration Manuelle dans Jenkins

Si vous préférez configurer les credentials manuellement ou si la configuration automatique ne fonctionne pas :

#### Accès à l'Interface Jenkins

1. Ouvrir dans un navigateur : `http://<IP_JENKINS>:8080`
2. Se connecter avec :
   - Username : `admin`
   - Password : `admin123` (ou celui configuré dans `.env`)

#### Configuration des Credentials Azure Container Registry

1. **Manage Jenkins** → **Credentials** → **System** → **Global credentials (unrestricted)**
2. Cliquer sur `acr-credentials`
3. Cliquer sur **Update**
4. Remplir :
   - **Username** : `whanosacr123` (nom de l'ACR)
   - **Password** : Mot de passe récupéré via `az acr credential show`
5. Cliquer sur **Save**

#### Configuration des Credentials Azure

1. **Manage Jenkins** → **Credentials** → **System** → **Global credentials**
2. Pour chaque credential Azure, cliquer sur **Update** et remplir :

**azure-client-id** :
- **Kind** : Secret text
- **Secret** : Valeur de `ARM_CLIENT_ID`

**azure-client-secret** :
- **Kind** : Secret text
- **Secret** : Valeur de `ARM_CLIENT_SECRET`

**azure-tenant-id** :
- **Kind** : Secret text
- **Secret** : Valeur de `ARM_TENANT_ID`

**azure-subscription-id** :
- **Kind** : Secret text
- **Secret** : Valeur de `ARM_SUBSCRIPTION_ID`

#### Configuration des Credentials Git (HTTPS)

1. **Manage Jenkins** → **Credentials** → **System** → **Global credentials**
2. Cliquer sur `git-credentials-id`
3. **Update** :
   - **Username** : Votre username GitHub
   - **Password** : Votre Personal Access Token (PAT) GitHub
4. **Save**

#### Configuration des Credentials Git (SSH)

##### Étape 1 : Générer une Clé SSH (si pas déjà fait)

```bash
# Générer une nouvelle paire de clés SSH
ssh-keygen -t rsa -b 4096 -C "jenkins@whanos" -f ~/.ssh/jenkins_rsa

# Afficher la clé publique pour l'ajouter à GitHub
cat ~/.ssh/jenkins_rsa.pub
```

##### Étape 2 : Ajouter la Clé Publique à GitHub

1. Aller sur GitHub → **Settings** → **SSH and GPG keys**
2. Cliquer sur **New SSH key**
3. Coller le contenu de `~/.ssh/jenkins_rsa.pub`
4. **Add SSH key**

##### Étape 3 : Configurer dans Jenkins

1. **Manage Jenkins** → **Credentials** → **System** → **Global credentials**
2. Cliquer sur `git-ssh-credentials-id`
3. **Update** :
   - **Kind** : SSH Username with private key
   - **Username** : `git`
   - **Private Key** : **Enter directly**
   - Coller le contenu complet de `~/.ssh/jenkins_rsa` (avec `-----BEGIN` et `-----END`)
4. **Save**

> **Important** : Inclure les lignes `-----BEGIN OPENSSH PRIVATE KEY-----` et `-----END OPENSSH PRIVATE KEY-----` !

#### Vérification des Credentials

Créer un job de test Jenkins pour vérifier que tous les credentials sont correctement configurés :

1. **New Item** → **Freestyle project** → Nom : `test-credentials`
2. **Build Steps** → **Execute shell** :
   ```bash
   echo "Testing credentials..."
   echo "ACR_USER: ${ACR_USER:+defined}${ACR_USER:-undefined}"
   echo "AZURE_CLIENT_ID: ${AZURE_CLIENT_ID:+defined}${AZURE_CLIENT_ID:-undefined}"
   ```
3. **Save** et **Build Now**

### Récupération des Credentials ACR

Pour récupérer les credentials ACR à tout moment :

```bash
# Via Azure CLI
az acr credential show --name whanosacr123

# Via Terraform outputs (après terraform apply)
cd terraform
terraform output acr_admin_username
terraform output -raw acr_admin_password
```

---

## 🔄 Fonctionnement Complet du Projet WHANOS

### Architecture Générale

```
┌─────────────────────────────────────────────────────────────────┐
│                    DÉVELOPPEUR                                  │
│                         │                                        │
│                    Git Push                                    │
│                         ▼                                        │
│              ┌──────────────────────┐                          │
│              │   GitHub Repository   │                          │
│              │   (Private/Public)    │                          │
│              └──────────┬─────────────┘                          │
│                         │                                        │
│                    Webhook                                        │
│                    (Polling)                                      │
│                         ▼                                        │
│              ┌──────────────────────┐                          │
│              │   Jenkins CI/CD      │                          │
│              │   (sur VM Azure)     │                          │
│              │                      │                          │
│              │  1. Clone Repo      │                          │
│              │  2. Detect Language│                          │
│              │  3. Build Image     │                          │
│              │  4. Push to ACR     │                          │
│              │  5. Deploy to AKS   │                          │
│              └──────────┬─────────────┘                          │
│                         │                                        │
│              ┌───────────┴───────────┐                          │
│              │                       │                          │
│              ▼                       ▼                          │
│    ┌──────────────────┐    ┌──────────────────┐               │
│    │  Azure Container │    │  Azure Kubernetes│               │
│    │  Registry (ACR)  │    │  Service (AKS)  │               │
│    │                  │    │                  │               │
│    │  whanosacr123    │    │  2-10 nodes      │               │
│    │  .azurecr.io     │    │  Auto-scaling    │               │
│    └──────────────────┘    └──────────────────┘               │
│                                                               │
└─────────────────────────────────────────────────────────────────┘
```

### Workflow d'un Déploiement

#### 1. Lier un Projet au Pipeline

1. **Jenkins** → **link-project** job
2. Remplir les paramètres :
   - **REPO_URL** : URL HTTPS ou SSH du dépôt Git
   - **BRANCH** : Branche à surveiller (par défaut `main` ou `master`)
3. **Build Now**

#### 2. Détection Automatique du Langage

Jenkins analyse automatiquement le contenu du dépôt pour détecter le langage :

| Fichier/Pattern | Langage Détecté | Base Image |
|-----------------|-----------------|------------|
| `Makefile` | C | `whanos-c` |
| `app/pom.xml` | Java | `whanos-java` |
| `package.json` | JavaScript | `whanos-javascript` |
| `requirements.txt` | Python | `whanos-python` |
| `app/main.bf` ou `main.bf` | Befunge | `whanos-befunge` |
| `app/main.go` | Go | `whanos-go` |

#### 3. Build et Push de l'Image Docker

Le script `cube.sh` effectue automatiquement :

1. **Détection du langage** et sélection de la base image appropriée
2. **Build Docker** :
   - Si `Dockerfile` présent → Build avec Dockerfile personnalisé
   - Sinon → Build avec image standalone Whanos
3. **Tag de l'image** : `<registry>/<repo-name>:<build-number>`
4. **Authentification Azure** :
   ```bash
   az login --service-principal \
     -u "${AZURE_CLIENT_ID}" \
     -p "${AZURE_CLIENT_SECRET}" \
     --tenant "${AZURE_TENANT_ID}"
   ```
5. **Login ACR** :
   ```bash
   # Méthode 1: Credentials explicites
   docker login "${REGISTRY}" -u "${ACR_USER}" -p "${ACR_PASS}"
   
   # Méthode 2: Azure CLI (si credentials manquants)
   az acr login --name "${ACR_NAME}"
   ```
6. **Push vers ACR** : `docker push "${IMAGE_NAME}"`

#### 4. Déploiement sur Kubernetes

Si le fichier `whanos.yml` est présent à la racine du dépôt :

```yaml
deployment:
  replicas: 2
  ports:
    - 8080
  resources:
    requests:
      memory: "256Mi"
      cpu: "250m"
    limits:
      memory: "512Mi"
      cpu: "500m"
```

Le script génère automatiquement un manifest Kubernetes :

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: whanos-test  # Normalisé (underscores → tirets)
spec:
  replicas: 2
  selector:
    matchLabels:
      app: whanos-test
  template:
    metadata:
      labels:
        app: whanos-test
    spec:
      containers:
        - name: whanos-test
          image: whanosregistry.azurecr.io/whanos-test:1
          ports:
            - containerPort: 8080
```

Le déploiement est appliqué avec `kubectl apply -f k8s-deploy.yaml`.

#### 5. Exposition du Service

Si des ports sont définis dans `whanos.yml`, un service LoadBalancer est automatiquement créé :

```bash
kubectl expose deployment whanos-test \
  --type=LoadBalancer \
  --port=8080 \
  --target-port=8080
```

L'application devient accessible via l'IP publique du LoadBalancer Azure.

### Normalisation des Noms Kubernetes

Les noms des déploiements Kubernetes sont automatiquement normalisés pour respecter [RFC 1123](https://kubernetes.io/docs/concepts/overview/working-with-objects/names/#rfc-1123-label-names) :

- **Remplacement des underscores** `_` par des tirets `-`
- **Conversion en minuscules**
- **Suppression des caractères non valides**
- **Vérification des extrémités** (doivent être alphanumériques)

Exemples :
- `whanos_test` → `whanos-test`
- `MyApp_V2` → `myapp-v2`
- `project.name` → `projectname`

### Surveillance Continue (Polling)

Chaque job créé par `link-project` vérifie automatiquement les changements toutes les **60 secondes** :

```groovy
triggers {
    cron('* * * * *')  // Toutes les minutes
}
```

Si un nouveau commit est détecté sur la branche surveillée, un nouveau build est automatiquement déclenché.

### Gestion des Erreurs

Le script `cube.sh` gère plusieurs scénarios d'erreur :

1. **Langage non détecté** : Build échoue avec message d'erreur
2. **Échec d'authentification Azure** : Message d'erreur détaillé avec codes
3. **Échec de connexion ACR** : Tentative avec plusieurs méthodes (credentials, Azure CLI, admin credentials)
4. **Échec de déploiement Kubernetes** : Erreur affichée dans la console Jenkins
5. **Validation Kubernetes** : Normalisation automatique des noms invalides

---

## 🆕 Derniers Ajouts et Améliorations

### 1. Normalisation des Noms Kubernetes

**Problème résolu** : Les noms de déploiements avec underscores (`whanos_test`) causaient des erreurs de validation Kubernetes.

**Solution** : Normalisation automatique dans `cube.sh` :
```bash
RAW_NAME=$(basename "$PROJECT_DIR")
DEPLOYMENT_NAME=$(echo "$RAW_NAME" | tr '_' '-' | tr '[:upper:]' '[:lower:]' | sed 's/[^a-z0-9-]//g' | sed 's/^[^a-z0-9]*//;s/[^a-z0-9]*$//')
```

### 2. Gestion Améliorée de l'Authentification ACR

**Problème résolu** : Échecs fréquents de connexion à l'ACR.

**Solution** : Triple méthode de fallback :
1. Credentials explicites (`ACR_USER`/`ACR_PASS`)
2. Azure CLI (`az acr login`)
3. Récupération automatique des credentials admin

### 3. Permissions Automatiques sur l'ACR

**Ajout Terraform** : Attribution automatique du rôle `AcrPush` au Service Principal :

```hcl
resource "azurerm_role_assignment" "acr_push_jenkins" {
  scope                = azurerm_container_registry.acr.id
  role_definition_name = "AcrPush"
  principal_id         = data.azurerm_client_config.current.object_id
}
```

### 4. Copie Automatique du Fichier `.env`

**Ajout Terraform** : Provisioner `file` pour copier automatiquement le `.env` sur la VM :

```hcl
provisioner "file" {
  source      = "../whanos-jenkins/.env"
  destination = "/home/${var.admin_username}/jenkins/.env"
}
```

### 5. Support SSH et HTTPS pour Git

**Amélioration** : Le job `link-project` détecte automatiquement le type d'URL Git et utilise les credentials appropriés :
- **HTTPS** : Utilise `git-credentials-id` (username/password)
- **SSH** : Utilise `git-ssh-credentials-id` (clé privée SSH)

---

## 🎓 Conclusion

Cette infrastructure **WHANOS** gérée avec Terraform sur Azure offre :

### ✅ Avantages Clés

- **Automatisation Complète** : Déploiement reproductible en quelques commandes
- **Infrastructure as Code** : Versionnage et traçabilité des changements
- **Scalabilité** : Autoscaling AKS et dimensionnement flexible
- **Sécurité** : Key Vault, isolation réseau, RBAC
- **Multi-environnements** : Gestion dev/staging/prod facilitée
- **Collaboration** : Backend distant avec verrouillage d'état

### 🎯 Conformité Projet

> ✅ **Déploiement automatisé d'une infrastructure complète sur le cloud, en utilisant un outil autre qu'Ansible.**

Cette solution répond parfaitement aux exigences du sujet en proposant :
- Un déploiement entièrement automatisé sur Azure
- L'utilisation de Terraform comme alternative à Ansible
- Une séparation claire entre Infrastructure (Terraform) et Déploiement Applicatif (Jenkins/AKS)
- Une architecture cloud-native moderne et scalable

### 📚 Ressources Complémentaires

- [Documentation officielle Terraform](https://developer.hashicorp.com/terraform/docs)
- [Provider Azure pour Terraform](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs)
- [Azure Kubernetes Service (AKS)](https://learn.microsoft.com/azure/aks/)
- [Azure Container Registry](https://learn.microsoft.com/azure/container-registry/)
- [Terraform Best Practices](https://www.terraform-best-practices.com/)

---

**📌 Version** : 2.0  
**📅 Dernière mise à jour** : Novembre 2025  
**👤 Projet** : WHANOS - Infrastructure Automation

---

## 📝 Changelog

### Version 2.0 (Novembre 2025)
- ✅ Ajout de la section complète sur la configuration des credentials Jenkins
- ✅ Documentation détaillée du fonctionnement complet du projet WHANOS
- ✅ Explication du workflow de déploiement automatique
- ✅ Documentation des derniers ajouts (normalisation Kubernetes, gestion ACR améliorée)
- ✅ Guide pas-à-pas pour la configuration manuelle des credentials SSH et HTTPS
- ✅ Explication du fichier `.env` et de son utilisation

### Version 1.0 (Octobre 2025)
- ✅ Infrastructure Terraform initiale
- ✅ Déploiement AKS, ACR, VM Jenkins
- ✅ Configuration de base