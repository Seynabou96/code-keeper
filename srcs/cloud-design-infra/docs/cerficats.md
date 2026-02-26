# ============ STAGING ============
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout privkey-staging.pem \
  -out fullchain-staging.pem \
  -subj "/C=SN/ST=Dakar/L=Dakar/O=CloudDesign/CN=cloud-design-staging.duckdns.org"

aws acm import-certificate \
  --certificate fileb://fullchain-staging.pem \
  --private-key fileb://privkey-staging.pem \
  --region us-east-1

# ============ PRODUCTION ============
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout privkey-prod.pem \
  -out fullchain-prod.pem \
  -subj "/C=SN/ST=Dakar/L=Dakar/O=CloudDesign/CN=cloud-design-prod.duckdns.org"

aws acm import-certificate \
  --certificate fileb://fullchain-prod.pem \
  --private-key fileb://privkey-prod.pem \
  --region us-east-1