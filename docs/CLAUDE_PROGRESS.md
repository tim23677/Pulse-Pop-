> Historischer Stand. Aktuell gelten ULTIMATE_FINAL_AUDIT.md, KNOWN_LIMITATIONS.md und TEST_REPORT.md.

# Arbeitsstand

Branch: `claude/inspiring-meitner-tc7820` (auf dem Remote vorhanden, kein Pull Request angelegt). Ausgangspunkt war c31ed62 auf main.

## Erledigt

Regelwerk Version 2 mit fünf neuen Spezialsteinen (Prisma, Nova, Zeit, Frost, Schwerkraft), strikte Zustandsprüfung in `PulseGame.from_dict`, Spielmodi über `GameModes` (Klassisch, Tagespuls, Zeitrennen, Endlos, Zen, Überleben, Aufgaben, Boss), fünf Bossbretter mit gelösten Referenzlösungen, gehärteter Spielstand mit verschachtelter Prüfung und Replay-Speicher, Lokalisierung Englisch und Deutsch (`Loc`, `locales/de.po`, erzeugt aus `tools/make_po.py`), Menü und Spielbildschirm für alle Modi, Wiederholung der besten Runde, Darstellung für alle Kosmetik-Kategorien mit Vorschau, Barrierefreiheit (Farbenblind-Palette, hoher Kontrast, weniger Bewegung, Textgröße), Skills und Agenten unter `.claude/`, CI-Workflows, Android-Debug-APK und Test-AAB, Icons, Store-Texte, Datenschutztext.

## Offen

Backend (Supabase: anonyme Konten, Cloud-Speicherstand, Bestenlisten, serverseitige Wiederholung des `tap_log`), Käufe und Werbung, Shop-Bildschirm, Saison- und Auftragsbildschirme überarbeiten, Aufstiegs- und Erfolgsanimationen, Zug-Vorschau, Gerätetests, iOS-Build, Leistungsmessung auf einem Gerät. Details in `docs/FINAL_REMAINING_TASKS.md`.

## Bekannte Probleme

Die Prüfsumme des Spielstands schützt nur vor Unfällen, nicht vor Bearbeitung. Der Simulationstest mit 1500 Spielen je Modus dauert mehrere Minuten. Die deutschen Texte stammen nicht von einer Muttersprachlerin oder einem Muttersprachler geprüft.

## Nächste Schritte

1. Backend-Migration 0002 und TypeScript-Port der Regeln mit Parität zu GDScript über Testvektoren.
2. Shop und Auftragsbildschirm ehrlich fertigstellen.
3. Gerätetest und Leistungsmessung.

## Tests

Siehe `docs/FINAL_TEST_REPORT.md`. Befehl: `tools/run_all_tests.sh`.
