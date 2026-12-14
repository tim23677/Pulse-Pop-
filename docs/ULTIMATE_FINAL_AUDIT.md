# Abschlussprüfung vom 14.12.2026

Ausgangspunkt: Commit 8303faf auf main. Ergebnis: Branch `claude/inspiring-meitner-tc7820`, main ist unverändert.
Nichts wurde veröffentlicht oder deployt. Nichts wurde auf einem echten Gerät geprüft.

## 1. Ursprünglicher Zustand
Spielbares Godot-4.5-Spiel mit 8 Modi, 50 Aufgaben, 5 Bossen, Kosmetik, Deutsch und Englisch. 1002 Einheitentests und
65 UI-Prüfungen liefen lokal fehlerfrei. Der CI-Lauf auf GitHub war rot. Online-Teil: eine SQL-Migration und ein Client gegen
einen Mock, ohne Oberfläche.

## 2. Gefundene Probleme
- CI rot: der Security-Check schlug auf ein Wort in einer Skill-Dokumentation an. Zugleich prüfte er `docs/` gar nicht.
- Datenverlust: ein Spielstand aus neuerer Version wurde überschrieben, eine beschädigte Datei zerstörte das gute Backup,
  eine fortgesetzte Runde ging bei einem App-Ende verloren, andere Modi löschten die gespeicherte Runde.
- Ausnutzbar: Tagespuls beliebig wiederholbar, Zeitstein plus Undo gab endlos Sekunden, der letzte Puls ließ sich durch
  Verlassen zurücknehmen, Undo behielt den Fortschritt von Farbzielen.
- Bedienung: die Android-Zurück-Taste beendete die App, Profil und Bestenlisten brachen Werte buchstabenweise um, der
  Überspringen-Knopf im Tutorial war leer, Partikel waren um ein Vielfaches zu groß, Zen-Punkte wurden nie gespeichert.
- Server: Migration 0001 ließ Nutzerkennungen und Zuglisten öffentlich lesen und erlaubte erneutes Einreichen nach
  Profillöschung.

## 3. Verbesserungen
Alle oben genannten Punkte sind behoben und durch Tests abgesichert. Dazu: Saison-Belohnungen bei zurückgestellter Uhr,
Vorschau der Tagesbelohnung, Cloud-Zusammenführung von Boss-Siegen und Aufgabenzähler, Texte der Farbziele (jetzt nach Form),
vertauschte Zahlen im deutschen Kettenziel, Umbruch langer Knopftexte.

## 4. Neue Funktionen
Zugvorschau, Markierung wirkungsloser Tipps, Undo-Animation, Countdown im Zeitrennen, Speichern nach jedem Puls,
"Runde beenden" in Zen, Wochen-Events und Boss-Events, sechstes Aufgabenkapitel, Fortschrittsanzeige bei Zielen,
Stufenanzeige in Endlos und Überleben, Kaufverlauf, serverseitige Score-Prüfung, Online-Client mit Gastkonto,
Synchronisation, Einreichen, Bestenlisten und Kontolöschung.

## 5. Geänderte Dateien
`git diff --name-status 8303faf` zeigt die vollständige Liste. Schwerpunkte: `scripts/systems/save_data.gd`,
`scripts/ui/{game_screen,screens,board_view,main,ui_kit,tutorial_screen}.gd`, `scripts/services/{online_service,save_merge}.gd`,
`scripts/data/{challenges,challenge_solutions,achievements,bosses}.gd`, die Testsuiten und die Dokumente.

## 6. Neue Dateien
`scripts/data/events.gd`, `scripts/gameplay/pulse_preview.gd`, `scripts/ui/online_screen.gd`, `backend/supabase/functions/`,
`backend/supabase/migrations/0002_score_verification.sql`, `backend/supabase/tests/`, `tools/make_vectors.gd`,
`tools/check_events.gd`, `tests/{suite_events.gd,security_check_test.sh,online_http_test.gd,online_stub_server.mjs}`,
`docs/BACKEND_SETUP.md`, dieses Dokument.

## 7. Neue Abhängigkeiten
Keine im Spiel. Für Tests zusätzlich Node 22 (CI) und ein lokales PostgreSQL für die Datenbanktests.

## 8. Sicherheit
Scanner repariert und getestet. Score-Prüfung mit strikter Wiederholung der Züge, Serverzeit, Ratenbegrenzung und Schutz vor
Doppeleinreichung. Row Level Security lokal getestet. Keine Schlüssel im Repository. Offen: keine externe Prüfung, kein Test
gegen ein echtes Supabase-Projekt, Spielstand lokal veränderbar.

## 9. Performance
Regelwerk auf dem Entwicklungsrechner: 1,3 bis 1,5 ms je Puls, Tipp-Funktion 40 bis 44 ms. Bildrate, Speicher, Akku und
Startzeit auf Telefonen wurden nicht gemessen.

## 10. Gameplay
Kernmechanik und Regelversion 2 unverändert, gespeicherte Lösungen und Tagesbretter bleiben gültig. Kapitel 5 und 6 sind
deutlich schwerer (ein einfacher Bot gewinnt dort 2 von 10). Drei der neuen Level brauchten niedrigere Ziele (52, 57, 58).
Kein Test mit Menschen.

## 11. UI/UX
Jeder Bildschirm wird in beiden Sprachen bei normaler und großer Schrift auf zerdrückte Texte und zu schmale Knöpfe geprüft.
Aufnahmen stammen aus einem virtuellen Display mit 1080x1920. Notches und Tablets wurden nicht geprüft.

## 12. Testergebnisse
Voller Lauf auf Commit 5d06408 mit 10.000 Zufallsspielen (`docs/TEST_REPORT.md`): Einheiten- und Simulationstests
1155 bestanden, 0 fehlgeschlagen. UI-Prüfung 165 bestanden. HTTP-Test des Online-Clients und Lint bestanden.
Server-Tests 18 von 18, Datenbanktests bestanden, Security-Check ohne Befund, 104 Wochen- und 26 Boss-Events gewinnbar.

## 13. GitHub Actions
Der Lauf für Commit 5d06408 war erfolgreich (Run 49272961494), einschließlich Server-, Datenbank- und Security-Schritt.
Die Workflows für Android- und iOS-Release wurden nie ausgeführt.

## 14. Android
Debug-APK mit dem Endstand gebaut: targetSdk 36, compileSdk 35, nur VIBRATE, 16-KB-Ausrichtung. Nicht installiert.
Kein Release-Build mit eigenem Schlüssel, das AAB wurde nach der Anhebung nicht neu gebaut.

## 15. iOS
Nicht gebaut. Braucht macOS, Xcode und ein Apple-Entwicklerkonto.

## 16. Backend
Implementiert und lokal getestet, nicht deployt. Im verbundenen Supabase-Konto liegt ein leeres Projekt, das nicht verändert
wurde. Anleitung: `docs/BACKEND_SETUP.md`.

## 17. Monetarisierung
Nur Schnittstellen und Test-Provider. Keine Werbung, keine Käufe, keine Belegprüfung auf dem Server.

## 18. Datenschutz
Die Standardversion nutzt kein Netz und sammelt nichts. Der Text in `docs/PRIVACY_POLICY.md` hat noch Platzhalter des
Herausgebers. Vor dem Einschalten der Online-Funktionen müssen der Text im Spiel und die Store-Angaben geändert werden.
Kein Analytics-Endpunkt, keine Einwilligungsabfrage.

## 19. Offene externe Abhängigkeiten
Freigabe zum Deployen auf Supabase, Play-Console- und Apple-Konto, Upload-Schlüssel, echte Geräte, Impressum und
Kontaktadressen, endgültige Paketkennung, gegebenenfalls Werbenetzwerk und Store-Produkte.

## 20. Verbleibende Schritte bis zum Release
1. Auf mindestens zwei Android-Geräten und einem iPhone spielen: Touch, Ton, Vibration, Ränder, Bildrate.
2. Spieltests mit Menschen, danach Balance anpassen.
3. Upload-Schlüssel erzeugen, Release-Workflow ausführen, AAB testen.
4. Datenschutz- und Supportseite veröffentlichen, Store-Screenshots erstellen, Fragebögen ausfüllen.
5. Entscheiden, ob Online-Funktionen in die erste Version sollen.

Nicht umgesetzt: saisonale Sonder-Events mit eigener Kosmetik, Analytics-Einwilligung, E-Mail-Konten und Anzeigenamen,
Ketten-Vorschau über den ersten Pop hinaus, Änderungen an der Zufallsverteilung der Startbretter.

## Bewertung

| Bereich | Note von 10 | Begründung |
|---|---|---|
| Gameplay | 6 | tragfähige Idee und viele Modi, Spielspaß und Balance ungeprüft |
| Codequalität | 7 | Regeln sauber getrennt und getestet, UI-Dateien groß und von Hand gebaut |
| UI/UX | 6 | lesbar und konsistent, schlicht, nur im virtuellen Display gesehen |
| Performance | 5 | Regeln schnell, auf Geräten nichts gemessen |
| Sicherheit | 7 | gute Grundlagen, keine externe Prüfung und kein echter Server |
| Testing | 8 | breite automatische Tests mit CI, keine Gerätetests |
| Online-Architektur | 6 | vollständig gebaut, nie gegen den echten Dienst gelaufen |
| Monetarisierung | 2 | nur Schnittstellen |
| Store Readiness | 3 | Konten, Schlüssel, Geräte, Screenshots und Rechtstexte fehlen |
| Gesamteindruck | 6 | solider Stand für interne Tests, noch kein Release |
