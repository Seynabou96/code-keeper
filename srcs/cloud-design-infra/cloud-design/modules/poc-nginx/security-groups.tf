resource "aws_security_group" "sg" {
  description = "Allow http and https"
  vpc_id      = var.vpc_id
  name        = "nginx-sg-${local.env}"

  ingress {
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  ingress {
    # SSH restreint à l'IP admin déclarée dans var.ssh_allowed_cidr.
    # Pas de valeur par défaut volontairement : ça force quiconque
    # réactive ce module (aujourd'hui commenté dans environments/*)
    # à fournir explicitement SON adresse IP publique en /32
    # (ex: "203.0.113.42/32"), jamais 0.0.0.0/0.
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.ssh_allowed_cidr]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "nginx-sg-${local.env}"
  }
}