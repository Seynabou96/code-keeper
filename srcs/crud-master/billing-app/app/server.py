import pika
import json
import logging
from sqlalchemy import create_engine, Column, Integer, String
from sqlalchemy.orm import declarative_base, sessionmaker
import os
import time
from dotenv import load_dotenv
from pika.exceptions import AMQPConnectionError, ConnectionClosedByBroker

# Configuration du logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(levelname)s - %(message)s'
)

# Chargement des variables d'environnement
load_dotenv()


def get_required_env(var_name: str) -> str:
    value = os.getenv(var_name)
    if not value:
        raise RuntimeError(f"La variable d'environnement {var_name} est requise")
    return value


# Configuration de la base de données
Base = declarative_base()
billing_db_url = get_required_env('BILLING_DB_URL')
engine = create_engine(billing_db_url)
Session = sessionmaker(bind=engine)


class Order(Base):
    __tablename__ = 'orders'
    id = Column(Integer, primary_key=True)
    user_id = Column(Integer, nullable=False)
    number_of_items = Column(Integer, nullable=False)
    total_amount = Column(Integer, nullable=False)


Base.metadata.create_all(engine)

# Configuration RabbitMQ
rabbitmq_url = get_required_env('RABBITMQ_URL')
rabbitmq_queue = get_required_env('RABBITMQ_QUEUE')

RETRY_DELAY = 5  # secondes entre deux tentatives de reconnexion


# Callback pour traitement des messages
def callback(ch, method, properties, body):
    session = Session()
    try:
        data = json.loads(body)
        logging.info(f"Commande reçue : {data}")
        order = Order(
            user_id=data['user_id'],
            number_of_items=data['number_of_items'],
            total_amount=data['total_amount']
        )
        session.add(order)
        session.commit()
        logging.info(f"Commande enregistrée : {order}")
        ch.basic_ack(delivery_tag=method.delivery_tag)
    except Exception as e:
        logging.error(f"Erreur lors du traitement de la commande : {e}")
        session.rollback()
    finally:
        session.close()


def consume_forever():
    """
    Boucle infinie :
    - se connecte à RabbitMQ
    - déclare la queue
    - démarre start_consuming()
    - en cas de perte de connexion, attend puis réessaie
    """
    connection = None
    channel = None

    while True:
        try:
            logging.info("Connexion à RabbitMQ...")
            params = pika.URLParameters(rabbitmq_url)
            # tu peux ajuster heartbeat si besoin
            params.heartbeat = 60

            connection = pika.BlockingConnection(params)
            channel = connection.channel()

            channel.queue_declare(queue=rabbitmq_queue, durable=True)
            channel.basic_qos(prefetch_count=1)
            channel.basic_consume(queue=rabbitmq_queue, on_message_callback=callback)

            logging.info("Connexion à RabbitMQ réussie, démarrage de la consommation...")
            channel.start_consuming()

        except (AMQPConnectionError, ConnectionClosedByBroker) as e:
            logging.error(f"Connexion RabbitMQ perdue : {e}. Nouvelle tentative dans {RETRY_DELAY} secondes...")
            try:
                if channel and channel.is_open:
                    channel.close()
            except Exception:
                pass
            try:
                if connection and connection.is_open:
                    connection.close()
            except Exception:
                pass
            time.sleep(RETRY_DELAY)
            # la boucle while True recommence : nouvelle connexion + start_consuming

        except KeyboardInterrupt:
            logging.info("Arrêt demandé (KeyboardInterrupt). Fermeture de la connexion RabbitMQ...")
            try:
                if channel and channel.is_open:
                    channel.close()
            except Exception:
                pass
            try:
                if connection and connection.is_open:
                    connection.close()
            except Exception:
                pass
            break

        except Exception as e:
            logging.error(f"Erreur inattendue dans le consommateur : {e}. Nouvelle tentative dans {RETRY_DELAY} secondes...")
            try:
                if channel and channel.is_open:
                    channel.close()
            except Exception:
                pass
            try:
                if connection and connection.is_open:
                    connection.close()
            except Exception:
                pass
            time.sleep(RETRY_DELAY)


if __name__ == "__main__":
    logging.info("Démarrage du consommateur billing-app (avec reconnexion automatique)...")
    consume_forever()
