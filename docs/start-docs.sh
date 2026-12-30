#!/bin/bash
# Script to launch Whanos documentation

# Aller dans le dossier racine du projet
cd "$(dirname "$0")/.."

# Dossier de l'environnement virtuel
VENV_DIR=".venv"

# Vérifie si le venv existe déjà
if [ ! -d "$VENV_DIR" ]; then
  echo "Création d'un environnement virtuel Python..."
  python3 -m venv $VENV_DIR
fi

# Active le venv
echo "Activation de l'environnement virtuel..."
source $VENV_DIR/bin/activate

# Installe MkDocs si nécessaire
if ! python -m pip show mkdocs > /dev/null 2>&1; then
  echo "Installation de MkDocs et du thème Material..."
  pip install --upgrade pip
  pip install mkdocs mkdocs-material
fi

# Lance le serveur local
echo "Lancement de la documentation..."
mkdocs serve
