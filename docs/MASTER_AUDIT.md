> Historischer Stand. Aktuell gelten ULTIMATE_FINAL_AUDIT.md, KNOWN_LIMITATIONS.md und TEST_REPORT.md.

# Master audit

Basis: Repository `tim23677/Pulse-Pop-`, Ausgangsstand c31ed62 (Godot 4.5, GDScript, rund 5.600 Zeilen). Arbeitsbranch `claude/inspiring-meitner-tc7820`. Jeder Eintrag nennt Problem, Datei, Ursache, Auswirkung, Schwere, Fix, Test und Status. Die Art ist Bug (B), fehlende Funktion (F), Designproblem (D) oder externe Abhängigkeit (E). Status: behoben, offen, extern blockiert.

## Befunde

| Nr | Art | Problem | Datei | Ursache | Auswirkung | Schwere | Fix | Test | Status |
|----|-----|---------|-------|---------|------------|---------|-----|------|--------|
| 1 | B | Beschädigter oder manipulierter Spielstand stürzt ab | `scripts/gameplay/pulse_game.gd` (`from_dict`) | Typisierte Zuweisungen ohne Prüfung der Datentypen | Skriptfehler beim Laden eines fortgesetzten Spiels | hoch | Strikte Typ- und Bereichsprüfung, atomares Laden, Ablehnung künftiger Regelversionen | `suite_rules2.gd`, `suite_robust.gd` (Fuzz mit 400 Fällen) | behoben |
| 2 | B | Riesige Zahl als `tap_log` lässt den Prozess scheinbar endlos laufen | `pulse_game.gd` | `for v in <int>` über ungeprüfte Daten | Speicherüberlauf, App-Absturz beim Start | hoch | Typprüfung, Begrenzung auf `MAX_LOG` | `suite_rules2.gd` (Zustands-Fuzz) | behoben |
| 3 | B | Verschachtelte Speicherdaten werden nicht validiert | `scripts/systems/save_data.gd` (`_sanitize`) | Nur Top-Level-Felder geprüft | Falsche Typen in Aufträgen, Saison, Einstellungen, Wiederholungen | mittel | Aufgeteilte Bereinigung je Bereich, Resume über `from_dict` geprüft | `suite_robust.gd` | behoben |
| 4 | B | Laufzeitfehler lassen den Testlauf grün | `tools/run_all_tests.sh` | Godot beendet sich nach SCRIPT ERROR mit Code 0 | Fehler bleiben unentdeckt | hoch | Log wird auf SCRIPT ERROR und Parse Error geprüft | jeder Lauf des Skripts | behoben |
| 5 | D | Fünf Kosmetik-Kategorien (Skin, Hintergrund, Partikel, Rahmen, Kombo) hatten keinen Darstellungscode, waren aber kaufbar | `scripts/data/cosmetics.gd`, `scripts/ui/*` | Nur Theme und Pulse-Effekt waren angebunden | Käufe ohne sichtbare Wirkung | hoch | Darstellung für alle Kategorien, Vorschau im Looks-Bildschirm | `ui_smoke.gd`, Test je Kosmetik-ID | behoben |
| 6 | B | Fortgesetztes Tagespuls-Spiel nutzt immer das heutige Datum | `scripts/ui/game_screen.gd` | Tag wurde beim Fortsetzen neu berechnet | Ergebnis landet am falschen Tag | mittel | Tag steht in den Resume-Optionen | `ui_smoke.gd` | behoben |
| 7 | F | Keine neuen Spezialsteine, keine weiteren Modi | `pulse_game.gd`, `game_modes.gd` | Nicht vorhanden | Wenig Tiefe | mittel | Prisma, Nova, Zeit, Frost, Schwerkraft; Zen, Überleben, Boss | `suite_rules2.gd`, Simulation | behoben |
| 8 | F | Keine Lokalisierung | gesamte UI | Texte fest im Code | Nur Englisch | mittel | `Loc`, `locales/de.po`, Sprachwahl | `suite_loc.gd`, `ui_smoke.gd` | behoben |
| 9 | F | Einstellungen `colorblind`, `high_contrast`, `reduce_motion`, `text_scale` ohne Wirkung | `save_data.gd` | Schlüssel angelegt, nirgends gelesen | Leere Einstellungen | mittel | Siehe Barrierefreiheit | `ui_smoke.gd` | behoben |
| 10 | D | Der Shop-Bildschirm ist ein Platzhalter | `screens.gd` | Keine Käufe in dieser Version | Irreführender Menüpunkt | niedrig | Ehrlicher Hinweis, keine Fake-Käufe | `ui_smoke.gd` | offen |
| 11 | F | Bestenlisten nur lokal | `screens.gd`, `backend/` | Backend nicht angebunden | Kein Online-Vergleich | mittel | Supabase-Migration und Replay-Prüfung | Golden-Vektoren | extern blockiert (kein Projekt, keine Zugangsdaten) |
| 12 | E | Android- und iOS-Export nie ausgeführt | `export_presets.cfg`, `.github/workflows` | Keine Toolchain im Repository | Unklar, ob Builds gelingen | hoch | Debug-APK und Test-AAB gebaut, Workflows mit actionlint geprüft | Build-Lauf | Android lokal gebaut, auf keinem Gerät getestet; iOS nicht gebaut |

## Nachweise

Der Ausgangslauf von `tools/run_all_tests.sh` (500 simulierte Spiele) ergab 425 bestandene Prüfungen, 0 Fehler, 46 UI-Prüfungen, Lint ohne Befund. Nach den Änderungen dieser Arbeit läuft die Einheitensuite mit 981 Prüfungen ohne Fehler. Die zahlenmäßige Endabnahme steht in `docs/FINAL_TEST_REPORT.md`.

## Bewusst nicht geändert

Kernmechanik (7x7, Pulse, Kettenreaktion), Challenge-Konfigurationen und deren Referenzlösungen, das Speicherformat v2 samt Migration von v1. Neue Steine wirken nur über `special_weights2`, damit alte Challenges unverändert lösbar bleiben.
