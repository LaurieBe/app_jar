import json
import threading
import time
import unittest
from http.server import ThreadingHTTPServer
from urllib.request import Request, urlopen
from unittest.mock import patch

import api


class ScraperApiTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.server = ThreadingHTTPServer(("127.0.0.1", 0), api.ScraperApiHandler)
        cls.server_thread = threading.Thread(
            target=cls.server.serve_forever,
            daemon=True,
        )
        cls.server_thread.start()
        cls.base_url = f"http://127.0.0.1:{cls.server.server_port}"

    @classmethod
    def tearDownClass(cls):
        cls.server.shutdown()
        cls.server.server_close()
        cls.server_thread.join()

    def _request_json(self, path, method="GET"):
        request = Request(f"{self.base_url}{path}", method=method)
        with urlopen(request, timeout=2) as response:
            return response.status, json.loads(response.read().decode("utf-8"))

    def _wait_for_status(self, search_id, expected_status):
        deadline = time.monotonic() + 2
        while time.monotonic() < deadline:
            _, payload = self._request_json(f"/search/{search_id}")
            if payload["status"] == expected_status:
                return payload
            time.sleep(0.01)
        self.fail(f"Recherche {search_id} non passée à l’état {expected_status}.")

    def test_post_accepts_search_and_exposes_progress_and_results(self):
        started = threading.Event()
        release = threading.Event()

        def fake_search(query, limit):
            self.assertEqual(query, "magnolia")
            self.assertEqual(limit, api.MAX_RESULTS)
            started.set()
            release.wait(timeout=2)
            return [
                {
                    "name": "Magnolia étoilé",
                    "url": "https://www.promessedefleurs.com/magnolia.html",
                }
            ]

        try:
            with patch.object(api, "rechercher_candidats", side_effect=fake_search):
                status_code, accepted = self._request_json(
                    "/search?q=magnolia",
                    method="POST",
                )
                self.assertEqual(status_code, 202)
                self.assertEqual(accepted["status"], "queued")
                self.assertTrue(started.wait(timeout=1))

                running = self._wait_for_status(
                    accepted["search_id"],
                    "running",
                )
                self.assertEqual(running["phase"], "catalogue")

                release.set()
                completed = self._wait_for_status(
                    accepted["search_id"],
                    "completed",
                )
                self.assertEqual(
                    completed["results"],
                    [{"id": 0, "name": "Magnolia étoilé"}],
                )
                self.assertNotIn("url", completed["results"][0])
        finally:
            release.set()

    def test_details_endpoint_loads_only_a_candidate_from_its_search(self):
        with patch.object(
            api,
            "rechercher_candidats",
            return_value=[
                {
                    "name": "Magnolia étoilé",
                    "url": "https://www.promessedefleurs.com/magnolia.html",
                }
            ],
        ):
            _, accepted = self._request_json(
                "/search?q=magnolia",
                method="POST",
            )
            self._wait_for_status(accepted["search_id"], "completed")

        plant = {
            "url": "https://www.promessedefleurs.com/magnolia.html",
            "nom_complet": "Magnolia étoilé",
            "image_url":
                "https://www.promessedefleurs.com/images/magnolia-thumb.jpg",
        }
        with patch.object(api, "scraper_fiche", return_value=plant) as scrape:
            status_code, details = self._request_json(
                f"/search/{accepted['search_id']}/plants/0",
            )

        self.assertEqual(status_code, 200)
        self.assertEqual(details, plant)
        scrape.assert_called_once_with(
            "https://www.promessedefleurs.com/magnolia.html",
        )

    def test_post_exposes_scraper_failures(self):
        with self.assertLogs(api.LOGGER, level="ERROR"):
            with patch.object(
                api,
                "rechercher_candidats",
                side_effect=ValueError("Catalogue indisponible"),
            ):
                status_code, accepted = self._request_json(
                    "/search?q=magnolia",
                    method="POST",
                )
                self.assertEqual(status_code, 202)

                failed = self._wait_for_status(accepted["search_id"], "failed")

        self.assertEqual(failed["error"], "Catalogue indisponible")


if __name__ == "__main__":
    unittest.main()
