# Paket 5: Entwürfe und Stand

Alle sieben Punkte sind gebaut. Abweichungen von den Entwürfen unten:
Teilen läuft über `scripts/services/native_bridge.gd` und das Android-Plugin in `native/android` mit `addons/pulsepop_native`.
Für iOS gibt es kein natives Plugin: Teilen kopiert in die Zwischenablage, die Erinnerung wird nicht angeboten, es erscheint keine Bewertungsfrage.
Absturzberichte gehen an die eigene Supabase-Funktion `crash-report` (nicht deployt). Neue Sprachen sind Spanisch und Französisch,
die Texte hat kein Muttersprachler geprüft. Nichts davon wurde auf einem Gerät getestet.

## Ursprüngliche Entwürfe

Aufwand: klein = wenige Dateien, nur GDScript. Mittel = neue Seite oder mehrere Stellen, gut testbar. Groß = native Plugins für Android und iOS, hier nicht auf Geräten prüfbar.

## 1. Duell per Code (mittel)
Ein kurzer Text enthält Modus, Seed, Zielpunktzahl, Regelversion und Prüfzeichen. Kein Server. Modi: Klassisch, Endlos, Überleben (Zeitrennen hängt an der Uhr, Daily lässt sich schon vergleichen).
Dateien: neu `scripts/systems/duel_code.gd` und `scripts/ui/pages/duel_page.gd`; `result_view.gd`, `screens.gd`, `game_screen.gd`, `save_data.gd`, `make_po.py`, Tests.
Vorschlag: Duellrunden zählen nicht für Rekorde oder Bestenlisten, weil der Seed bekannt ist.

## 2. Teilen mit Ergebnisbild (groß)
Das Bild wird im Spiel gezeichnet (`SubViewport`), das Teilen-Menü braucht je ein kleines Plugin für Android und iOS. Die Zwischenablage bleibt als Rückfall.
Dateien: neu `scripts/services/share_service.gd`, `scripts/ui/share_card.gd`, Plugin unter `android/` und `ios/`; `result_view.gd`, `export_presets.cfg`.

## 3. Daily-Erinnerung, Standard aus (groß)
Lokale Benachrichtigung ohne Server. Android ab 13 fragt nach der Berechtigung, erst beim Einschalten.
Dateien: neu `scripts/services/reminder_service.gd`, Plugin für beide Systeme; `settings_page.gd`, `save_data.gd`, Datenschutztext.

## 4. Absturzberichte nach Einwilligung (mittel)
Skriptfehler sammeln (Logger-Schnittstelle von Godot 4.5) und erst nach Zustimmung senden. Abstürze des nativen Teils erfasst das so nicht, dafür gibt es die Berichte der Store-Konsolen.
Dateien: neu `scripts/services/crash_log.gd`; `consent.gd`, `consent_screen.gd`, Datenschutzerklärung.
Offen: Wohin senden (eigene Supabase-Tabelle oder Dienst)? Ohne Ziel wird nur lokal gesammelt.

## 5. Bitte um Store-Bewertung (mittel)
Nach neuem Rekord oder gewonnener Aufgabe, frühestens nach 10 Runden, höchstens alle 60 Tage. Die Regel ist in GDScript testbar, der Dialog braucht je ein Plugin.
Dateien: neu `scripts/services/review_policy.gd`, Plugins; `result_view.gd`, `save_data.gd`.

## 6. Weitere Sprachen (mittel je Sprache)
`tools/make_po.py` wird auf eine Tabelle je Sprache umgestellt, rund 550 Texte je Sprache. Ohne Prüfung durch Muttersprachler bleiben es Entwürfe. Chinesisch, Japanisch und Koreanisch brauchen zusätzlich Schriftdateien.
Offen: Welche Sprachen?

## 7. Statistik und Zwischenanzeigen anschließen (klein)
`Analytics.track` an Rundenende, Tutorial, Aufgabenende und Spezialsteinen aufrufen. Ohne Ziel bleiben die Ereignisse im Puffer. Zwischenanzeigen: Methode in `ad_service.gd`, Aufruf zwischen Runden nach `ad_policy.gd`, Schalter bleibt aus.
Dateien: `game_screen.gd`, `tutorial_screen.gd`, `ad_service.gd`, Tests.
