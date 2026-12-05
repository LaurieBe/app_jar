import unittest
from unittest.mock import Mock, patch

from scraper_plantes import rechercher_candidats


class SearchCandidateTests(unittest.TestCase):
    def test_returns_catalogue_names_without_loading_plant_details(self):
        response = Mock()
        response.json.return_value = [
            {
                "type": "product",
                "title": "Magnolia stellata Rosea - Magnolia étoilé",
                "url": "https://www.promessedefleurs.com/magnolia.html",
            },
            {
                "type": "category",
                "title": "Magnolias",
                "url": "https://www.promessedefleurs.com/magnolias.html",
            },
            {
                "type": "product",
                "title": "Magnolia externe",
                "url": "https://example.test/magnolia.html",
            },
        ]

        with patch("scraper_plantes.requests.get", return_value=response) as get:
            candidates = rechercher_candidats("magnolia", limit=5)

        get.assert_called_once()
        self.assertEqual(
            candidates,
            [
                {
                    "name": "Magnolia stellata Rosea - Magnolia étoilé",
                    "url": "https://www.promessedefleurs.com/magnolia.html",
                }
            ],
        )


if __name__ == "__main__":
    unittest.main()
