# =============================================================================
# Makefile — Cloud Design (infra Terraform)
#
# $(firstword $(MAKEFILE_LIST)) : ne jamais coder en dur le nom du fichier,
# pour que ce Makefile reste correct même invoqué via un chemin relatif
# (make -f ../Makefile, includes, etc.).
# =============================================================================

MAKEFILE_PATH := $(firstword $(MAKEFILE_LIST))

.PHONY: scan-infra

# Scan de sécurité de l'infra Terraform (misconfigurations IaC), pas des
# images Docker (voir les .trivyignore par service dans srcs/ pour ça).
# --exit-code 0 : on liste, on ne fait pas échouer la commande — ce Makefile
# n'est pas branché sur un pipeline CI/CD (l'infra n'a pas de .gitlab-ci.yml
# ici), il sert de vérification manuelle locale.
scan-infra:
	@echo "🔍 Scan Trivy (config IaC) — cloud-design Terraform"
	trivy config --severity HIGH,CRITICAL --exit-code 0 --ignorefile .trivyignore .
