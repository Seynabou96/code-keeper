#!/bin/bash
# =============================================================
# create-iam-pipeline-user.sh
# Version FINALE - Wildcards sur servicediscovery, route53, iam
# =============================================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'
export AWS_PAGER=""

print_step() { echo -e "\n${BLUE}===> $1${NC}"; }
print_ok()   { echo -e "${GREEN}✔ $1${NC}"; }
print_warn() { echo -e "${YELLOW}⚠ $1${NC}"; }
print_err()  { echo -e "${RED}✘ $1${NC}"; exit 1; }

IAM_USER="gitlab-pipeline-user"
POLICY_NAME="GitLabPipelinePolicy"
GROUP_NAME="GitLabPipelineGroup"

ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
REGION=$(aws configure get region)

[ -z "$ACCOUNT_ID" ] && print_err "Impossible de récupérer le Account ID."
[ -z "$REGION" ]     && read -p "AWS Region (ex: us-east-1) : " REGION

print_step "Configuration"
echo -e "  Account ID : ${ACCOUNT_ID}"
echo -e "  Region     : ${REGION}"

# =============================================================
# POLICY
# =============================================================
print_step "Création/mise à jour de la policy IAM"

cat > /tmp/iam-policy.json << EOF
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ECRGetToken",
      "Effect": "Allow",
      "Action": ["ecr:GetAuthorizationToken"],
      "Resource": "*"
    },
    {
      "Sid": "ECRPushPull",
      "Effect": "Allow",
      "Action": [
        "ecr:BatchCheckLayerAvailability",
        "ecr:GetDownloadUrlForLayer",
        "ecr:BatchGetImage",
        "ecr:PutImage",
        "ecr:InitiateLayerUpload",
        "ecr:UploadLayerPart",
        "ecr:CompleteLayerUpload",
        "ecr:DescribeRepositories",
        "ecr:ListImages",
        "ecr:CreateRepository",
        "ecr:DeleteRepository",
        "ecr:TagResource",
        "ecr:ListTagsForResource"
      ],
      "Resource": [
        "arn:aws:ecr:${REGION}:${ACCOUNT_ID}:repository/api-gateway",
        "arn:aws:ecr:${REGION}:${ACCOUNT_ID}:repository/api-gateway-app",
        "arn:aws:ecr:${REGION}:${ACCOUNT_ID}:repository/inventory-app",
        "arn:aws:ecr:${REGION}:${ACCOUNT_ID}:repository/inventory-database",
        "arn:aws:ecr:${REGION}:${ACCOUNT_ID}:repository/billing-app",
        "arn:aws:ecr:${REGION}:${ACCOUNT_ID}:repository/billing-database",
        "arn:aws:ecr:${REGION}:${ACCOUNT_ID}:repository/billing-rabbitmq"
      ]
    },
    {
      "Sid": "ECSFullAccess",
      "Effect": "Allow",
      "Action": ["ecs:*"],
      "Resource": "*"
    },
    {
      "Sid": "EC2FullAccess",
      "Effect": "Allow",
      "Action": ["ec2:*"],
      "Resource": "*"
    },
    {
      "Sid": "ELBFullAccess",
      "Effect": "Allow",
      "Action": ["elasticloadbalancing:*"],
      "Resource": "*"
    },
    {
      "Sid": "AutoScalingFullAccess",
      "Effect": "Allow",
      "Action": [
        "autoscaling:*",
        "application-autoscaling:*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "CloudWatchFullAccess",
      "Effect": "Allow",
      "Action": [
        "cloudwatch:*",
        "logs:*"
      ],
      "Resource": "*"
    },
    {
      "Sid": "IAMFullAccess",
      "Effect": "Allow",
      "Action": ["iam:*"],
      "Resource": "*"
    },
    {
      "Sid": "SecretsManagerAccess",
      "Effect": "Allow",
      "Action": [
        "secretsmanager:GetSecretValue",
        "secretsmanager:DescribeSecret",
        "secretsmanager:GetResourcePolicy",
        "secretsmanager:ListSecrets",
        "secretsmanager:ListTagsForResource"
      ],
      "Resource": "arn:aws:secretsmanager:${REGION}:${ACCOUNT_ID}:secret:cloud-design/*"
    },
    {
      "Sid": "ServiceDiscoveryFullAccess",
      "Effect": "Allow",
      "Action": ["servicediscovery:*"],
      "Resource": "*"
    },
    {
      "Sid": "Route53FullAccess",
      "Effect": "Allow",
      "Action": ["route53:*"],
      "Resource": "*"
    },
    {
      "Sid": "ACMAccess",
      "Effect": "Allow",
      "Action": [
        "acm:ListCertificates",
        "acm:DescribeCertificate",
        "acm:GetCertificate",
        "acm:ListTagsForCertificate"
      ],
      "Resource": "*"
    },
    {
      "Sid": "S3TerraformBackend",
      "Effect": "Allow",
      "Action": ["s3:*"],
      "Resource": [
        "arn:aws:s3:::staging-cloud-design-ssm-2026",
        "arn:aws:s3:::staging-cloud-design-ssm-2026/*",
        "arn:aws:s3:::production-cloud-design-ssm-2026",
        "arn:aws:s3:::production-cloud-design-ssm-2026/*"
      ]
    },
    {
      "Sid": "DynamoDBAccess",
      "Effect": "Allow",
      "Action": [
        "dynamodb:GetItem",
        "dynamodb:PutItem",
        "dynamodb:DeleteItem",
        "dynamodb:DescribeTable"
      ],
      "Resource": "arn:aws:dynamodb:${REGION}:${ACCOUNT_ID}:table/terraform-state-lock"
    },
    {
      "Sid": "KMSAccess",
      "Effect": "Allow",
      "Action": [
        "kms:Decrypt",
        "kms:GenerateDataKey",
        "kms:DescribeKey",
        "kms:Encrypt",
        "kms:ReEncrypt*"
      ],
      "Resource": "*"
    }
  ]
}
EOF

sed -i "s/\${REGION}/$REGION/g" /tmp/iam-policy.json
sed -i "s/\${ACCOUNT_ID}/$ACCOUNT_ID/g" /tmp/iam-policy.json

if ! jq . /tmp/iam-policy.json > /dev/null 2>&1; then
  print_err "Le fichier JSON est invalide"
fi
print_ok "JSON valide"

POLICY_ARN="arn:aws:iam::${ACCOUNT_ID}:policy/${POLICY_NAME}"
EXISTING=$(aws iam list-policies --scope Local \
  --query "Policies[?PolicyName=='${POLICY_NAME}'].Arn" \
  --output text 2>/dev/null)

if [ -n "$EXISTING" ]; then
  print_warn "Policy ${POLICY_NAME} existe déjà — mise à jour..."

  VERSIONS=$(aws iam list-policy-versions \
    --policy-arn "$POLICY_ARN" \
    --query 'length(Versions)' \
    --output text)

  if [ "$VERSIONS" -ge 5 ]; then
    OLDEST=$(aws iam list-policy-versions \
      --policy-arn "$POLICY_ARN" \
      --query 'Versions[?IsDefaultVersion==`false`] | [-1].VersionId' \
      --output text)
    aws iam delete-policy-version \
      --policy-arn "$POLICY_ARN" \
      --version-id "$OLDEST"
    print_ok "Ancienne version $OLDEST supprimée"
  fi

  aws iam create-policy-version \
    --policy-arn "$POLICY_ARN" \
    --policy-document file:///tmp/iam-policy.json \
    --set-as-default \
    --output table
  print_ok "Policy mise à jour"
else
  aws iam create-policy \
    --policy-name "$POLICY_NAME" \
    --policy-document file:///tmp/iam-policy.json \
    --description "Policy GitLab CI/CD pipeline - cloud-design" \
    --output table
  print_ok "Policy ${POLICY_NAME} créée"
fi

rm -f /tmp/iam-policy.json

# =============================================================
# GROUPE
# =============================================================
print_step "Groupe IAM"

GROUP_EXISTS=$(aws iam get-group --group-name "$GROUP_NAME" \
  --query 'Group.GroupName' --output text 2>/dev/null || echo "")

if [ -z "$GROUP_EXISTS" ]; then
  aws iam create-group --group-name "$GROUP_NAME" --output table
  print_ok "Groupe ${GROUP_NAME} créé"
else
  print_warn "Groupe ${GROUP_NAME} existe déjà"
fi

aws iam attach-group-policy \
  --group-name "$GROUP_NAME" \
  --policy-arn "$POLICY_ARN"
print_ok "Policy attachée au groupe"

# =============================================================
# UTILISATEUR
# =============================================================
print_step "Utilisateur IAM ${IAM_USER}"

USER_EXISTS=$(aws iam get-user --user-name "$IAM_USER" \
  --query 'User.UserName' --output text 2>/dev/null || echo "")

if [ -z "$USER_EXISTS" ]; then
  aws iam create-user \
    --user-name "$IAM_USER" \
    --tags Key=Project,Value=code-keeper Key=Purpose,Value=gitlab-pipeline \
    --output table
  print_ok "Utilisateur ${IAM_USER} créé"
else
  print_warn "Utilisateur ${IAM_USER} existe déjà"
fi

aws iam add-user-to-group \
  --user-name "$IAM_USER" \
  --group-name "$GROUP_NAME"
print_ok "Utilisateur ajouté au groupe ${GROUP_NAME}"

# =============================================================
# ACCESS KEYS
# =============================================================
print_step "Génération des Access Keys"

EXISTING_KEYS=$(aws iam list-access-keys \
  --user-name "$IAM_USER" \
  --query 'AccessKeyMetadata[*].AccessKeyId' \
  --output text)

if [ -n "$EXISTING_KEYS" ]; then
  print_warn "Suppression des anciennes clés..."
  for KEY_ID in $EXISTING_KEYS; do
    aws iam delete-access-key \
      --user-name "$IAM_USER" \
      --access-key-id "$KEY_ID"
    print_ok "Clé $KEY_ID supprimée"
  done
fi

KEYS=$(aws iam create-access-key \
  --user-name "$IAM_USER" \
  --output json)

NEW_ACCESS_KEY=$(echo "$KEYS" | jq -r '.AccessKey.AccessKeyId')
NEW_SECRET_KEY=$(echo "$KEYS" | jq -r '.AccessKey.SecretAccessKey')

# =============================================================
# RÉSUMÉ
# =============================================================
echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}   ✔ IAM Pipeline User créé/mis à jour !   ${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""
echo -e "${YELLOW}Permissions élargies dans cette version :${NC}"
echo -e "  + servicediscovery:* (wildcard — plus de surprises)"
echo -e "  + route53:*          (wildcard — zones privées complètes)"
echo -e "  + iam:*              (wildcard — tous les profils/rôles)"
echo ""
echo -e "${RED}  AWS_ACCESS_KEY_ID     : ${NEW_ACCESS_KEY}${NC}"
echo -e "${RED}  AWS_SECRET_ACCESS_KEY : ${NEW_SECRET_KEY}${NC}"
echo -e "  AWS_DEFAULT_REGION    : ${REGION}"
echo -e "  AWS_ACCOUNT_ID        : ${ACCOUNT_ID}"
echo ""

cat > .pipeline-credentials.tmp << CREDS
AWS_ACCESS_KEY_ID=${NEW_ACCESS_KEY}
AWS_SECRET_ACCESS_KEY=${NEW_SECRET_KEY}
AWS_DEFAULT_REGION=${REGION}
AWS_ACCOUNT_ID=${ACCOUNT_ID}
CREDS

echo -e "${YELLOW}Credentials sauvegardés dans .pipeline-credentials.tmp${NC}"
echo -e "${RED}  ⚠ rm .pipeline-credentials.tmp après usage${NC}"