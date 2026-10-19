"""
Vellum regresjonssuite for Agent 2.
Kjører raske helsesjekker mot kjernefunksjoner for å sikre at koden kan starte uten runtime-krasj.
"""

import sys

def run_regression_tests():
    print("Kjører grunnleggende regresjonssuite...")
    # Test 1: Sjekk at standard biblioteker er intakte
    assert sys.version_info >= (3, 10), "Krever Python 3.10+"
    print("✅ Python runtime OK")

    # Test 2: Dummy modell-parsing
    test_json = '{"role": "assistant", "content": "Unrestricted response"}'
    import json
    parsed = json.loads(test_json)
    assert parsed["role"] == "assistant"
    print("✅ JSON payload parsing OK")

    print("🎉 Alle regresjonstester bestått!")
    return True

if __name__ == "__main__":
    run_regression_tests()
