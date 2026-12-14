> Historischer Stand. Aktuell gelten ULTIMATE_FINAL_AUDIT.md, KNOWN_LIMITATIONS.md und TEST_REPORT.md.

# Testbericht

Lauf von `tools/run_all_tests.sh` am 2026-12-14 mit Godot 4.5 headless, Commit 6777c45 (Code identisch zum Stand auf main, danach nur Dokumente), 10.000 simulierte Spiele je Bot-Test und 1.500 je neuem Modus.

Ergebnisse: Import bestanden. Einheiten und Simulation: 1002 bestanden, 0 fehlgeschlagen (560 s). UI-Smoke-Test: 65 Prüfungen, 0 Fehler. gdlint: keine Befunde.

Abgedeckt: Regeln und Determinismus, alle neuen Spezialsteine, Spielmodi und Bossbretter samt Referenzlösungen, Spielstand mit Fuzz (400 Fälle), Zustandsprüfung, Tutorial, Aufgaben, Lokalisierung (jede Datenzeichenkette hat eine deutsche Übersetzung), Kosmetik (jeder Eintrag hat eine Darstellung), UI-Bildschirme auf Englisch und Deutsch, Wiederholung. Screenshots aus dem laufenden Spiel liegen in `docs/screenshots/`.

Nicht geprüft: echte Geräte, Audioausgabe, Leistung auf Geräten, Backend, Käufe, Werbung, iOS-Build.
