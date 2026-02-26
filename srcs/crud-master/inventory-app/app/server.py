import logging
import os
import time

from flask import Flask, request, jsonify, Response
from flask_sqlalchemy import SQLAlchemy
from sqlalchemy import text
from sqlalchemy.exc import OperationalError
from dotenv import load_dotenv


# --------------------------------------------------------------------
# Logging de debug dans un fichier du conteneur
# --------------------------------------------------------------------
logging.basicConfig(
    filename="/tmp/inventory_app_debug.log",
    level=logging.DEBUG,
    format="%(asctime)s %(levelname)s %(message)s",
)
logging.debug("SERVER.PY BOOT")

# --------------------------------------------------------------------
# Chargement des variables d'environnement (.env en local, ENV en prod)
# --------------------------------------------------------------------
load_dotenv()
logging.debug("DOTENV OK")

# --------------------------------------------------------------------
# Configuration Flask / SQLAlchemy
# --------------------------------------------------------------------
app = Flask(__name__)

db_url = os.getenv("INVENTORY_DB_URL")
if not db_url:
    logging.error("INVENTORY_DB_URL is not set")
else:
    logging.debug("INVENTORY_DB_URL=%s", db_url)

app.config["SQLALCHEMY_DATABASE_URI"] = db_url
app.config["SQLALCHEMY_ENGINE_OPTIONS"] = {
    "connect_args": {"connect_timeout": 5}
}
app.config["SQLALCHEMY_TRACK_MODIFICATIONS"] = False

db = SQLAlchemy(app)
logging.debug("SQLAlchemy initialisé")

# --------------------------------------------------------------------
# Modèle Movie
# --------------------------------------------------------------------
class Movie(db.Model):
    __tablename__ = "movie"
    id = db.Column(db.Integer, primary_key=True)
    title = db.Column(db.String(100), nullable=False)
    description = db.Column(db.Text)


# --------------------------------------------------------------------
# Healthcheck
# --------------------------------------------------------------------
@app.route("/health")
def health():
    return "OK", 200


# --------------------------------------------------------------------
# Routes collection /api/movies
# --------------------------------------------------------------------
@app.route("/api/movies", methods=["GET", "POST", "DELETE"])
def handle_movies():
    if request.method == "GET":
        title_filter = request.args.get("title")
        query = Movie.query
        if title_filter:
            query = query.filter(Movie.title.ilike(f"%{title_filter}%"))
        movies = query.all()
        return jsonify(
            [{"id": m.id, "title": m.title, "description": m.description} for m in movies]
        )

    elif request.method == "POST":
        data = request.get_json()
        if not data or "title" not in data:
            return jsonify({"error": "Missing required title"}), 400
        movie = Movie(title=data["title"], description=data.get("description"))
        db.session.add(movie)
        db.session.commit()
        return (
            jsonify(
                {"id": movie.id, "title": movie.title, "description": movie.description}
            ),
            200,
        )

    elif request.method == "DELETE":
        Movie.query.delete()
        db.session.commit()
        return Response(status=204)

    else:
        return jsonify({"error": "Method not allowed"}), 405


# --------------------------------------------------------------------
# Routes item /api/movies/<id>
# --------------------------------------------------------------------
@app.route("/api/movies/<int:id>", methods=["GET", "PUT", "DELETE"])
def handle_movie(id):
    movie = Movie.query.get_or_404(id)

    if request.method == "GET":
        return jsonify(
            {"id": movie.id, "title": movie.title, "description": movie.description}
        )

    elif request.method == "PUT":
        data = request.get_json()
        if not data or "title" not in data:
            return jsonify({"error": "Missing required title"}), 404
        movie.title = data.get("title", movie.title)
        movie.description = data.get("description", movie.description)
        db.session.commit()
        return jsonify(
            {"id": movie.id, "title": movie.title, "description": movie.description}
        )

    elif request.method == "DELETE":
        db.session.delete(movie)
        db.session.commit()
        return Response(status=204)

    else:
        return jsonify({"error": "Method not allowed"}), 405


# --------------------------------------------------------------------
# Initialisation automatique de la DB avec retry
# --------------------------------------------------------------------
def init_db_with_retry(max_retries: int = 10, delay: int = 5) -> None:
    """Créer les tables avec retry, sans faire crasher le process."""
    for attempt in range(1, max_retries + 1):
        with app.app_context():
            try:
                logging.debug("INIT_DB attempt %s/%s", attempt, max_retries)
                # Vérifie la connexion (fail fast si DNS / réseau / credentials HS)
                db.session.execute(text("SELECT 1"))
                # Crée les tables (dont movie) si elles n'existent pas
                db.create_all()
                logging.info("INIT_DB OK")
                return
            except OperationalError as e:
                logging.error(
                    "INIT_DB OperationalError (attempt %s/%s): %s",
                    attempt,
                    max_retries,
                    e,
                )
            except Exception:
                logging.exception(
                    "INIT_DB unexpected error (attempt %s/%s)",
                    attempt,
                    max_retries,
                )

        time.sleep(delay)

    logging.error(
        "INIT_DB: failed after %s attempts, continuing without tables",
        max_retries,
    )


# Appel au démarrage du process (et pas en phase de build)
init_db_with_retry()


# --------------------------------------------------------------------
# Entrée principale
# --------------------------------------------------------------------
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8080)
