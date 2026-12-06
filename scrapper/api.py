import logging
import json
import os
import re
import threading
import time
import uuid
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlsplit

import requests

from scraper_plantes import rechercher_candidats, scraper_fiche, scraper_recherche

HOST = os.environ.get("SCRAPER_API_HOST", "127.0.0.1")
PORT = int(os.environ.get("SCRAPER_API_PORT", 8765))
MAX_RESULTS = 5
LOGGER = logging.getLogger(__name__)
SEARCHES = {}
SEARCHES_LOCK = threading.Lock()


def _estimated_seconds():
    return 1


def _run_search(search_id, query):
    with SEARCHES_LOCK:
        SEARCHES[search_id].update(
            status="running",
            phase="catalogue",
            completed=0,
            total=0,
        )

    LOGGER.info("Recherche démarrée (id=%s, terme=%r).", search_id, query)
    started_at = time.monotonic()

    try:
        candidates = rechercher_candidats(query, limit=MAX_RESULTS)
    except Exception as error:
        LOGGER.exception("Échec de la recherche %s.", search_id)
        with SEARCHES_LOCK:
            SEARCHES[search_id].update(
                status="failed",
                error=str(error) or "La recherche a échoué. Consulte les logs de l’API.",
            )
        return

    duration = time.monotonic() - started_at
    with SEARCHES_LOCK:
        SEARCHES[search_id].update(
            status="completed",
            phase="completed",
            completed=len(candidates),
            total=len(candidates),
            candidates=candidates,
        )
    LOGGER.info(
        "Catalogue interrogé (id=%s) : %s résultat(s) en %.1f s.",
        search_id,
        len(candidates),
        duration,
    )


class ScraperApiHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        request = urlsplit(self.path)
        if request.path == "/search/estimate":
            LOGGER.info("Estimation de durée demandée.")
            self._send_json(
                200,
                {"estimated_seconds": _estimated_seconds()},
            )
            return

        details_route = re.fullmatch(
            r"/search/([0-9a-f]{32})/plants/([0-4])",
            request.path,
        )
        if details_route:
            self._send_plant_details(
                details_route.group(1),
                int(details_route.group(2)),
            )
            return

        if request.path.startswith("/search/"):
            search_id = request.path.removeprefix("/search/")
            with SEARCHES_LOCK:
                search = SEARCHES.get(search_id)
                payload = dict(search) if search is not None else None
            if payload is None:
                self._send_json(404, {"error": "Recherche introuvable."})
                return
            candidates = payload.pop("candidates", [])
            payload["results"] = [
                {"id": index, "name": candidate["name"]}
                for index, candidate in enumerate(candidates)
            ]
            payload["search_id"] = search_id
            payload["estimated_seconds"] = _estimated_seconds()
            self._send_json(200, payload)
            return

        if request.path != "/search":
            self._send_json(404, {"error": "Route introuvable."})
            return

        query = parse_qs(request.query).get("q", [""])[0].strip()
        if not self._validate_query(query):
            return

        LOGGER.info("Requête GET /search reçue (terme=%r).", query)
        self._run_legacy_search(query)

    def do_POST(self):
        request = urlsplit(self.path)
        if request.path != "/search":
            self._send_json(404, {"error": "Route introuvable."})
            return

        query = parse_qs(request.query).get("q", [""])[0].strip()
        if not self._validate_query(query):
            return

        LOGGER.info("Requête POST /search reçue (terme=%r).", query)
        search_id = uuid.uuid4().hex
        with SEARCHES_LOCK:
            SEARCHES[search_id] = {
                "status": "queued",
                "phase": "queued",
                "completed": 0,
                "total": 0,
                "candidates": [],
            }

        worker = threading.Thread(
            target=_run_search,
            args=(search_id, query),
            name=f"scraper-search-{search_id[:8]}",
            daemon=True,
        )
        LOGGER.info("Recherche acceptée par l’API (id=%s).", search_id)
        try:
            worker.start()
        except RuntimeError:
            with SEARCHES_LOCK:
                SEARCHES.pop(search_id, None)
            LOGGER.exception("Impossible de démarrer la recherche %s.", search_id)
            self._send_json(503, {"error": "Impossible de démarrer la recherche."})
            return

        self._send_json(
            202,
            {
                "search_id": search_id,
                "status": "queued",
                "phase": "queued",
                "completed": 0,
                "total": 0,
                "estimated_seconds": _estimated_seconds(),
            },
        )

    def _send_plant_details(self, search_id, candidate_index):
        with SEARCHES_LOCK:
            search = SEARCHES.get(search_id)
            candidates = search.get("candidates", []) if search else []
            if (
                search is None
                or search.get("status") != "completed"
                or candidate_index >= len(candidates)
            ):
                candidate_url = None
            else:
                candidate_url = candidates[candidate_index]["url"]

        if candidate_url is None:
            self._send_json(404, {"error": "Résultat de recherche introuvable."})
            return

        try:
            plant = scraper_fiche(candidate_url)
        except (requests.RequestException, ValueError) as error:
            LOGGER.exception("Échec du chargement d’une fiche %s.", search_id)
            self._send_json(502, {"error": f"Échec du chargement de la fiche : {error}"})
            return
        if plant is None:
            self._send_json(502, {"error": "Impossible de charger la fiche plante."})
            return
        self._send_json(200, plant)

    def _validate_query(self, query):
        if not query:
            self._send_json(400, {"error": "Le paramètre q est requis."})
            return False
        if len(query) > 100:
            self._send_json(
                400,
                {"error": "La recherche est limitée à 100 caractères."},
            )
            return False
        return True

    def _run_legacy_search(self, query):
        try:
            plants = scraper_recherche(query, limit=MAX_RESULTS)
        except (requests.RequestException, ValueError) as error:
            LOGGER.exception("Échec de la recherche legacy.")
            self._send_json(502, {"error": f"Échec de la recherche : {error}"})
            return
        self._send_json(200, plants)

    def _send_json(self, status_code: int, payload):
        body = json.dumps(payload, ensure_ascii=False).encode("utf-8")
        self.send_response(status_code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, format_string, *args):
        LOGGER.debug("%s - %s", self.address_string(), format_string % args)


if __name__ == "__main__":
    logging.basicConfig(
        level=logging.INFO,
        format="%(asctime)s %(levelname)s %(message)s",
    )
    print(f"API scraper disponible sur http://{HOST}:{PORT}")
    ThreadingHTTPServer((HOST, PORT), ScraperApiHandler).serve_forever()
