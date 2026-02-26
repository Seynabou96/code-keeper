#!/bin/bash

ENV="production"
DOMAIN="cloud-design-prod"

echo "🔄 Mise à jour de DuckDNS ($ENV) avec l'IP de l'ALB..."

# Récupérer le DNS de l'ALB
ALB_DNS=$(terraform output -raw alb_dns_name)
echo "ALB DNS : $ALB_DNS"

# Récupérer l'IP de l'ALB
ALB_IP=$(dig +short $ALB_DNS | head -n1)
echo "ALB IP : $ALB_IP"

# Vérifier que l'IP a été récupérée
if [ -z "$ALB_IP" ]; then
    echo "❌ Impossible de récupérer l'IP de l'ALB"
    exit 1
fi

# Récupérer le token depuis AWS Secrets Manager
DUCKDNS_TOKEN=$(aws secretsmanager get-secret-value \
  --secret-id cloud-design/duckdns-token \
  --region us-east-1 \
  --query "SecretString" \
  --output text | tr -d '{}\"')

echo "Token récupéré (premiers caractères) : ${DUCKDNS_TOKEN:0:8}..."

# Mettre à jour DuckDNS
RESPONSE=$(curl -s "https://www.duckdns.org/update?domains=${DOMAIN}&token=${DUCKDNS_TOKEN}&ip=${ALB_IP}&verbose=true")
echo "Réponse DuckDNS : $RESPONSE"

if [[ "$RESPONSE" == *"OK"* ]]; then
    echo "✅ DuckDNS mis à jour avec succès !"
    echo ""
    echo "Attendez 1-2 minutes pour la propagation DNS..."
    sleep 60
    
    echo ""
    echo "🧪 Test de résolution DNS..."
    nslookup ${DOMAIN}.duckdns.org
    
    echo ""
    echo "🚀 Test de l'API..."
    echo "HTTPS (avec certificat auto-signé) :"
    curl -k https://${DOMAIN}.duckdns.org/health
    
    echo ""
    echo "HTTP (redirection vers HTTPS) :"
    curl -I http://${DOMAIN}.duckdns.org/health
else
    echo "❌ Erreur lors de la mise à jour DuckDNS"
    exit 1
fi