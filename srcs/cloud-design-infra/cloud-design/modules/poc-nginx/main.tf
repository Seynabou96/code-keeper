
locals {
  env = var.env
}


data "aws_ami" "nginx" {
  owners      = ["amazon"]
  most_recent = true

  filter {
    name   = "name"
    values = ["amzn2-ami-hvm-*-x86_64-gp2"]
  }
}

resource "aws_instance" "nginx" {
  ami                         = data.aws_ami.nginx.id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.sg.id]
  associate_public_ip_address = true
  key_name                    = var.key_name

  user_data = <<-EOF
#!/bin/bash
set -e
exec > >(tee /var/log/user-data.log)
exec 2>&1

echo "=== Début du provisioning $(date) ==="

yum update -y
amazon-linux-extras install nginx1 -y
yum install -y openssl curl jq

rm -f /etc/nginx/conf.d/*

cat << 'NGINXCONF' > /etc/nginx/nginx.conf
user nginx;
worker_processes auto;
error_log /var/log/nginx/error.log notice;
pid /run/nginx.pid;

events {
    worker_connections 1024;
}

http {
    include /etc/nginx/mime.types;
    default_type application/octet-stream;
    
    log_format main '$remote_addr - $remote_user [$time_local] "$request" '
                    '$status $body_bytes_sent "$http_referer" '
                    '"$http_user_agent"';
    
    access_log /var/log/nginx/access.log main;
    sendfile on;
    tcp_nopush on;
    tcp_nodelay on;
    keepalive_timeout 65;
    types_hash_max_size 4096;
    
    # Resolver AWS VPC DNS
    resolver 169.254.169.253 valid=10s ipv6=off;
    resolver_timeout 5s;
    
    server {
        listen 80 default_server;
        server_name _;
        
        location / {
            # Utiliser une variable pour forcer la résolution DNS dynamique
            set $backend "api-gateway.cloud-design.local:3000";
            proxy_pass http://$backend;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            
            proxy_connect_timeout 60s;
            proxy_send_timeout 60s;
            proxy_read_timeout 60s;
        }
        
        location /health {
            access_log off;
            return 200 "OK\n";
            add_header Content-Type text/plain;
        }
    }
}
NGINXCONF

echo "Test de la configuration nginx..."
nginx -t

echo "Activation et démarrage de nginx..."
systemctl enable nginx
systemctl start nginx

systemctl status nginx --no-pager

echo "=== Fin du provisioning $(date) ==="
EOF
  tags = merge(
    {
      Name = "nginx-${local.env}"
    },
    var.tags
  )
}