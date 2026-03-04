#!/bin/bash
# =============================================================
# setup.sh — Code Keeper GitLab Setup
# À lancer après : vagrant up
# =============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

GITLAB_URL="http://192.168.56.11"
INVENTORY="inventory/hosts.yml"

# Se placer à la racine du projet
cd "$(dirname "$0")/.."

print_step() { echo -e "\n${BLUE}===> $1${NC}"; }
print_ok()   { echo -e "${GREEN}✔ $1${NC}"; }
print_warn() { echo -e "${YELLOW}⚠ $1${NC}"; }
print_err()  { echo -e "${RED}✘ $1${NC}"; exit 1; }

# =============================================================
# VÉRIFICATIONS INITIALES
# =============================================================
print_step "Vérification des prérequis"

command -v vagrant          &>/dev/null || print_err "vagrant non installé"
command -v ansible-playbook &>/dev/null || print_err "ansible-playbook non installé"
command -v ansible-galaxy   &>/dev/null || print_err "ansible-galaxy non installé"
command -v curl             &>/dev/null || print_err "curl non installé"
print_ok "Prérequis OK"

# Vérifier que la VM tourne
vagrant status | grep -q "running" \
  || print_err "La VM Vagrant n'est pas démarrée. Lance 'vagrant up' d'abord."
print_ok "VM Vagrant en cours d'exécution"

# Installer la collection community.general si besoin
print_step "Vérification des collections Ansible"
ansible-galaxy collection install community.general --upgrade
print_ok "Collection community.general OK"

# =============================================================
# ÉTAPE 1 — MOT DE PASSE ROOT
# =============================================================
print_step "Étape 1 — Récupération du mot de passe root GitLab"

ROOT_PASSWORD=$(vagrant ssh -c \
  "sudo grep 'Password:' /etc/gitlab/initial_root_password 2>/dev/null | awk '{print \$2}'" \
  2>/dev/null | tr -d '\r\n')

if [ -z "$ROOT_PASSWORD" ]; then
  print_warn "Mot de passe initial introuvable (déjà changé ou fichier supprimé)"
  read -p "Entre ton mot de passe root GitLab actuel : " ROOT_PASSWORD
else
  print_ok "Mot de passe root récupéré automatiquement"
fi

echo ""
echo -e "  ${YELLOW}GitLab URL  :${NC} ${GITLAB_URL}"
echo -e "  ${YELLOW}Login       :${NC} root"
echo -e "  Password   : \$(vagrant ssh -c 'sudo cat /etc/gitlab/initial_root_password')"
echo -e "             ou consulte : ${GITLAB_URL}/users/password/new"

# =============================================================
# ÉTAPE 2 — TOKEN ADMIN
# =============================================================
print_step "Étape 2 — Token Admin GitLab (PRIVATE-TOKEN)"

echo ""
echo "  1. Ouvre : ${GITLAB_URL}/-/user_settings/personal_access_tokens"
echo "  2. Connecte-toi avec : root / ${ROOT_PASSWORD}"
echo "  3. Crée un token nommé 'ansible-admin' avec les scopes :"
echo "     api, read_user, read_repository, write_repository"
echo "  4. Copie le token (commence par glpat-)"
echo ""
read -p "Colle ton GITLAB_TOKEN_ADMIN : " GITLAB_TOKEN_ADMIN
[ -z "$GITLAB_TOKEN_ADMIN" ] && print_err "Token admin vide"

# Vérifier le token via l'API GitLab
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
  --header "PRIVATE-TOKEN: ${GITLAB_TOKEN_ADMIN}" \
  "${GITLAB_URL}/api/v4/user")
[ "$HTTP_CODE" == "200" ] \
  && print_ok "Token admin valide (HTTP 200)" \
  || print_err "Token admin invalide (HTTP $HTTP_CODE) — vérifie les scopes"

export GITLAB_TOKEN_ADMIN

# =============================================================
# ÉTAPE 1b — CHANGEMENT DU MOT DE PASSE ROOT
# =============================================================
print_step "Étape 1b — Changement du mot de passe root"

read -s -p "Nouveau mot de passe root (min 12 chars) : " NEW_ROOT_PASSWORD
echo ""
[ ${#NEW_ROOT_PASSWORD} -lt 12 ] && print_err "Mot de passe trop court"

# Changer via l'API GitLab (user ID 1 = root)
HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" \
  --request PUT \
  --header "PRIVATE-TOKEN: ${GITLAB_TOKEN_ADMIN}" \
  --data "password=${NEW_ROOT_PASSWORD}&password_confirmation=${NEW_ROOT_PASSWORD}" \
  "${GITLAB_URL}/api/v4/users/1")

[ "$HTTP_CODE" == "200" ] \
  && print_ok "Mot de passe root changé avec succès" \
  || print_warn "Changement mot de passe failed (HTTP $HTTP_CODE) — change-le manuellement"

# =============================================================
# ÉTAPE 3 — RUNNER TOKENS
# =============================================================
print_step "Étape 3 — Tokens des runners GitLab"

echo ""
echo "  1. Va sur : ${GITLAB_URL}/admin/runners"
echo "  2. Clique 'New instance runner'"
echo "  3. Tags : shell,terraform | Description : gitlab-server-shell-runner"
echo "  4. Copie le token (commence par glrt-)"
echo ""
read -p "SHELL_RUNNER_TOKEN : " SHELL_RUNNER_TOKEN
[ -z "$SHELL_RUNNER_TOKEN" ] && print_err "Shell runner token vide"
export SHELL_RUNNER_TOKEN

echo ""
echo "  1. Crée un 2ème runner"
echo "  2. Tags : docker,python | Description : gitlab-server-docker-runner"
echo ""
read -p "DOCKER_RUNNER_TOKEN : " DOCKER_RUNNER_TOKEN
[ -z "$DOCKER_RUNNER_TOKEN" ] && print_err "Docker runner token vide"
export DOCKER_RUNNER_TOKEN

# =============================================================
# ÉTAPE 4 — CREDENTIALS AWS
# =============================================================
print_step "Étape 4 — Credentials AWS"

read -p "AWS_DEFAULT_REGION (ex: us-east-1) : " AWS_DEFAULT_REGION
read -p "AWS_ACCOUNT_ID                     : " AWS_ACCOUNT_ID
read -p "AWS_ACCESS_KEY_ID                  : " AWS_ACCESS_KEY_ID
read -s -p "AWS_SECRET_ACCESS_KEY              : " AWS_SECRET_ACCESS_KEY
echo ""

[ -z "$AWS_DEFAULT_REGION" ]    && print_err "AWS_DEFAULT_REGION vide"
[ -z "$AWS_ACCOUNT_ID" ]        && print_err "AWS_ACCOUNT_ID vide"
[ -z "$AWS_ACCESS_KEY_ID" ]     && print_err "AWS_ACCESS_KEY_ID vide"
[ -z "$AWS_SECRET_ACCESS_KEY" ] && print_err "AWS_SECRET_ACCESS_KEY vide"

export AWS_DEFAULT_REGION AWS_ACCOUNT_ID AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY
print_ok "Credentials AWS exportés"

# =============================================================
# ÉTAPE 5 — PASSWORDS UTILISATEURS
# =============================================================
print_step "Étape 5 — Mots de passe des utilisateurs GitLab"

read -s -p "Mot de passe pour dev1 (min 12 chars) : " DEV1_PASSWORD
echo ""
read -s -p "Mot de passe pour dev2 (min 12 chars) : " DEV2_PASSWORD
echo ""

[ ${#DEV1_PASSWORD} -lt 12 ] && print_err "Mot de passe dev1 trop court (min 12)"
[ ${#DEV2_PASSWORD} -lt 12 ] && print_err "Mot de passe dev2 trop court (min 12)"

export DEV1_PASSWORD DEV2_PASSWORD
print_ok "Mots de passe exportés"

# =============================================================
# ÉTAPE 6 — RUNNERS
# =============================================================
print_step "Étape 6 — Installation et enregistrement des runners"

ansible-playbook -i $INVENTORY playbooks/runners.yml \
  -e "shell_runner_token=${SHELL_RUNNER_TOKEN}" \
  -e "docker_runner_token=${DOCKER_RUNNER_TOKEN}" \
  && print_ok "Runners installés et enregistrés" \
  || print_err "Erreur lors de l'installation des runners"

# =============================================================
# ÉTAPE 7 — UTILISATEURS GITLAB
# =============================================================
print_step "Étape 7 — Création des utilisateurs GitLab"

ansible-playbook -i $INVENTORY playbooks/gitlab_users.yml \
  && print_ok "Utilisateurs dev1 et dev2 créés" \
  || print_err "Erreur lors de la création des utilisateurs"

# =============================================================
# ÉTAPE 8 — PROJETS ET VARIABLES CI/CD
# =============================================================
print_step "Étape 8 — Création des projets et variables CI/CD"

ansible-playbook -i $INVENTORY playbooks/gitlab_projects.yml \
  && print_ok "4 projets créés avec variables CI/CD  automatiquement injectées" \
  || print_err "Erreur lors de la création des projets"

# =============================================================
# ÉTAPE 9 — PUSH DU CODE SOURCE
# =============================================================
print_step "Étape 9 — Push du code source vers GitLab"

ansible-playbook -i $INVENTORY playbooks/push_repos.yml \
  && print_ok "Code source pushé sur les 4 repos GitLab" \
  || print_err "Erreur lors du push du code"

# =============================================================
# ÉTAPE 10 — PROTECTION DES BRANCHES (après le push !)
# =============================================================
print_step "Étape 10 — Configuration des protected branches"

ansible-playbook -i $INVENTORY playbooks/protect_branches.yml \
  && print_ok "Branches main protégées sur les 4 repos" \
  || print_err "Erreur lors de la protection des branches"

# =============================================================
# RÉSUMÉ FINAL
# =============================================================
echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}   ✔ Setup Code Keeper terminé !           ${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
echo -e "  GitLab URL : ${GITLAB_URL}"
echo -e "  Login      : root / ${NEW_ROOT_PASSWORD}"
echo ""
echo -e "${YELLOW}Repos créés :${NC}"
echo -e "  - ${GITLAB_URL}/root/inventory-app"
echo -e "  - ${GITLAB_URL}/root/billing-app"
echo -e "  - ${GITLAB_URL}/root/api-gateway"
echo -e "  - ${GITLAB_URL}/root/cloud-design-infra"
echo ""
echo -e "${YELLOW}Commandes utiles pour l'audit :${NC}"
echo -e "  ansible-playbook --list-tasks playbooks/gitlab.yml"
echo -e "  ansible-playbook --list-tasks playbooks/runners.yml"
echo -e "  vagrant ssh -c 'sudo gitlab-ctl status'"
echo -e "  vagrant ssh -c 'sudo systemctl status gitlab-runner'"
echo -e "  vagrant ssh -c 'sudo gitlab-runner list'"
echo ""