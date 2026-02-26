# DuckDNS Configuration for ALB

## 📋 Table of Contents
- [Prerequisites](#prerequisites)
- [Creating a DuckDNS Account](#creating-a-duckdns-account)
- [Domain name configuration](#domain-name-configuration)
- [Automatic IP update](#automatic-ip-update)
- [Verification](#verification)

---

## Prerequisites

- A GitHub, Google, Reddit, or Twitter account for DuckDNS authentication
- AWS CLI configured with the correct permissions
- Terraform deployed with ALB in place

---

## Creating a DuckDNS account

### Step 1: Create an account

1. Go to [https://www.duckdns.org](https://www.duckdns.org)
2. Click **“Sign in”** in the top right corner
3. Choose your authentication method (GitHub, Google, etc.)
4. Authorize DuckDNS to access your account

### Step 2: Save your token

Once logged in, you will see your **token** at the top of the page.

```bash
# Example token (yours will be different)
a1b2c3d4-e5f6-7890-abcd-ef1234567890
```

⚠️ **Important:** This token is confidential. Never share it or commit it to Git! It can be a secret manager as for this project (previewed in the duckdns update file).

---

## Domain name configuration

### Create your subdomain

1. In the **“domains”** section, enter the desired name in the field
```
   cloud-design
   ```

2. Click **“add domain”**

3. Your full domain will be:
```
   cloud-design.duckdns.org
   ```



### Verify that the domain has been created

```bash
nslookup cloud-design.duckdns.org
```

The domain should point to `0.0.0.0` by default.

---

## Automatic IP update

### Manual script (development)

#### 1. Save the token in AWS Secrets Manager

```bash
# Create the secret once
aws secretsmanager create-secret \
  --name cloud-design/duckdns-token \
  --secret-string “YOUR_DUCKDNS_TOKEN” \
  --region us-east-1
```

#### 2. Use the update script

The `scripts/update-duckdns.sh` script automatically updates the DuckDNS IP with the ALB IP.

```bash
# Make the script executable
chmod +x scripts/update-duckdns.sh

# Run the script
./scripts/update-duckdns.sh
```

**Script content:**
```bash
#!/bin/bash
# update-duckdns.sh

# Retrieve the token from AWS Secrets Manager
DUCKDNS_TOKEN=$(aws secretsmanager get-secret-value \
  --secret-id cloud-design/duckdns-token \
  --query “SecretString” \
  --output text)

DUCKDNS_DOMAIN="cloud-design"

# Retrieve the ALB DNS from Terraform
ALB_DNS=$(terraform output -raw alb_dns_name)

# Resolve the ALB IP
ALB_IP=$(dig +short $ALB_DNS | head -n1)

echo “🔄 Updating DuckDNS...”
echo “Domain: ${DUCKDNS_DOMAIN}.duckdns.org”
echo “New IP: $ALB_IP”

# Update DuckDNS
RESPONSE=$(curl -s “https://www.duckdns.org/update?domains=${DUCKDNS_DOMAIN}&token=${DUCKDNS_TOKEN}&ip=${ALB_IP}&verbose=true”)

if [[ “$RESPONSE” == *“OK”* ]]; then
    echo “✅ DuckDNS successfully updated!”
else
    echo “❌ Error updating DuckDNS”
    echo “Response: $RESPONSE”
    exit 1
fi
```

#### 3. Verify the update

```bash
# Wait for DNS propagation (1-2 minutes)
sleep 60

# Verify DNS resolution
nslookup cloud-design.duckdns.org

# Should return the ALB IP address
```

---

## Verification

### Test DNS resolution

```bash
# The domain must point to the ALB IP address
dig cloud-design.duckdns.org

# Compare with the ALB IP address
dig $(terraform output -raw alb_dns_name)
```

The IP addresses must match.

### Test HTTPS access

```bash
# With curl
curl -k https://cloud-design.duckdns.org/health

# Should return
{“status”:“ok”}
```

### Test the complete API

bash
# GET movies
curl -k https://cloud-design.duckdns.org/api/movies

# POST movie
curl -k -X POST https://cloud-design.duckdns.org/api/movies \
  -H “Content-Type: application/json” \
  -d ‘{“title”:“Test Movie”,‘description’:“Test via DuckDNS”}’
```

---

## Troubleshooting

### The domain does not resolve

```bash
# Check that DuckDNS is configured correctly
curl “https://www.duckdns.org/update?domains=cloud-design&token=VOTRE_TOKEN&verbose=true”

# Should return
OK
YOUR_IP
UPDATED
```

### The IP has changed (the ALB has been recreated)

```bash
# Restart the update script
./scripts/update-duckdns.sh
```

### Self-signed SSL certificate

The SSL certificate used is self-signed. For tests with `curl`, use the `-k` option:

```bash
curl -k https://cloud-design.duckdns.org/api/movies
```

For Postman:
1. Settings → SSL certificate verification → **OFF**

---

## Security

### ⚠️ NEVER do the following

- ❌ Commit the DuckDNS token to Git
- ❌ Share your token publicly
- ❌ Store the token in plain text in scripts

### ✅ Best practices

- ✅ Use AWS Secrets Manager to store the token
- ✅ Add `.env` to `.gitignore`
- ✅ Use environment variables
- ✅ Restrict access to the secret via IAM

### Configuring .gitignore

```bash
# .gitignore
.env
*.env
*.pem
*.key
scripts/update-duckdns.sh  # If the token is hardcoded (not recommended)
```

---

## Resources

- [Documentation officielle DuckDNS](https://www.duckdns.org/spec.jsp)
- [API DuckDNS](https://www.duckdns.org/install.jsp)
- [AWS Secrets Manager](https://docs.aws.amazon.com/secretsmanager/)

---


# Sur votre machine locale (Ubuntu)
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout privkey.pem \
  -out fullchain.pem \
  -subj "/C=SN/ST=Dakar/L=Dakar/O=CloudDesign/CN=cloud-design.duckdns.org"
  
  aws acm import-certificate \
  --certificate fileb://fullchain.pem \
  --private-key fileb://privkey.pem \
  --region eu-west-1

## Useful commands

```bash
# Manually update the IP address
curl “https://www.duckdns.org/update?domains=cloud-design&token=TOKEN&ip=IP&verbose=true”

# View the domain's current IP address
dig +short cloud-design.duckdns.org

# View the ALB's IP address
terraform output alb_dns_name
dig +short $(terraform output -raw alb_dns_name)

# Check the SSL certificate
openssl s_client -connect cloud-design.duckdns.org:443 -servername cloud-design.duckdns.org
```

[← Back to main README](../README.md)