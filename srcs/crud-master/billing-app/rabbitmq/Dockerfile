FROM debian:bullseye-slim

ARG DEBIAN_FRONTEND=noninteractive

# Installation minimale de RabbitMQ
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
        rabbitmq-server \
    && rm -rf /var/lib/apt/lists/*

# Activer le plugin de management (utile pour debug, optionnel)
RUN rabbitmq-plugins enable rabbitmq_management

# Copier et rendre exécutable l'entrypoint
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Port AMQP
EXPOSE 5672

# Port HTTP management (si tu veux le garder pour du debug interne VPC)
EXPOSE 15672

ENTRYPOINT ["/entrypoint.sh"]
