import json
from http.server import BaseHTTPRequestHandler, HTTPServer
from urllib.parse import parse_qs, urlsplit

import requests

from config import DELAI_ENTRE_REQUETES
from scraper_plantes import scraper_recherche

HOST = "127.0.0.1"
PORT = 8765
MAX_RESULTS = 5


class ScraperApiHandler(BaseHTTPRequestHandler):
    def do_GET(self):
        request = urlsplit(self.path)
        if request.path == "/search/estimate":
            estimated_seconds = max(
                1,
                (MAX_RESULTS - 1) * DELAI_ENTRE_REQUETES,
            )
            self._send_json(
                200,
                {"estimated_seconds": estimated_seconds},
            )
            return

        if request.path != "/search":
            self._send_json(404, {"error": "Route introuvable."})
            return

        query = parse_qs(request.query).get("q", [""])[0].strip()
        if not query:
            self._send_json(400, {"error": "Le paramètre q est requis."})
            return
        if len(query) > 100:
            self._send_json(400, {"error": "La recherche est limitée à 100 caractères."})
            return

        try:
            plants = scraper_recherche(query, limit=MAX_RESULTS)
        except (requests.RequestException, ValueError) as error:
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


if __name__ == "__main__":
    print(f"API scraper disponible sur http://{HOST}:{PORT}")
    HTTPServer((HOST, PORT), ScraperApiHandler).serve_forever()
