# Abschlussprüfung, zweite Runde (14.12.2026)

Ausgangspunkt: Commit bcb5b8c auf `claude/inspiring-meitner-tc7820`. Ergebnis: Branch `claude/ultimate-release`.
Nichts wurde in einem Store veröffentlicht oder deployt. Nichts wurde auf einem echten Gerät geprüft.
Statusbegriffe wie in `KNOWN_LIMITATIONS.md`: IMPLEMENTED, TESTED, VERIFIED, BLOCKED, NOT IMPLEMENTED.

## 1. Ursprünglicher Zustand
Spielbares Spiel mit 8 Modi, 60 Aufgaben, 5 Bossen, 11 Spezialsteinen, Online-Client und serverseitiger Score-Prüfung.
CI auf diesem Branch grün, auf main rot wegen eines Fehlalarms im Security-Check. Die Lücken aus der ersten Prüfung standen
in Abschnitt 20 der vorigen Fassung dieses Dokuments (in der Git-Historie).

## 2. Gefundene Probleme
Es fehlten Saison-Events mit eigener Optik, Ketten-Vorschau, Mastery, Replay-Steuerung, Anzeigenamen und
Kontowiederherstellung. Eine unabhängige Prüfung der neuen Änderungen fand danach: fehlender E-Mail-Satz im
Einwilligungstext, mehrfach nutzbares belohntes Undo, Vorschau ohne Bonus für ein leeres Brett, abweichendes Replay nach
Werbe-Undo, gelöschte Eingaben auf der Online-Seite, irreführende Meldungen bei der Wiederherstellung und unmarkierten
ersten Kettenschritt ohne Zugvorschau. Ein älterer Fehler beim Cloud-Merge konnte Saison-XP verlieren.

## 3. Änderungen
Alle Punkte aus Abschnitt 2 sind behoben. Für das Undo, den Vorschau-Bonus und den Cloud-Merge gibt es neue Tests; die
Text- und Oberflächenkorrekturen haben keinen eigenen Test. Offen bleibt: ein Kauf kann nach Neuinstallation eines
Gastkontos nicht auf das neue Konto übertragen werden.

## 4. Neue Funktionen (IMPLEMENTED, TESTED)
Ketten-Vorschau (Einstellung, standardmäßig aus), eigener Effekt und Ton je Spezialstein, Combo-Mastery mit fünf Rängen,
erweiterte Profilwerte, Fortschrittsbalken für Erfolge, vier saisonale Events mit exklusiver Optik, Boss-Trophäen,
Level-Meldung, Replay mit Pause, Einzelschritt und Tempo, Season-Pass-Spur, Anzeigename, E-Mail-Wiederherstellung,
serverseitige Kauferfassung. Die Online- und Kaufteile sind nur gegen Attrappen und ein lokales PostgreSQL getestet.

## 5. Geänderte Dateien
`git diff --name-status bcb5b8c`. Schwerpunkte: `scripts/ui/`, `scripts/systems/`, `scripts/services/`, `scripts/data/`.

## 6. Neue Dateien
`scripts/data/mastery.gd`, `scripts/ui/special_fx.gd`, `scripts/services/services.gd`,
`backend/supabase/migrations/0003_names_and_purchases.sql`, `backend/supabase/functions/verify-purchase/`,
`backend/supabase/functions/_shared/purchase.ts`, `tests/suite_features.gd` und neue Screenshots.

## 7. Installierte Werkzeuge
Nur in der Entwicklungsumgebung: Android SDK, Godot-Exportvorlagen und Debug-Schlüssel über `tools/android_setup.sh`.
Das Spiel hat keine neue Abhängigkeit.

## 8. Sicherheit
Security-Check ohne Befund, RLS-Tests bestanden, keine Schlüssel im Client. Der Server erfasst Käufe nur nach Bestätigung
durch eine Store-Prüfung, die noch nicht existiert. Namen haben keine Inhaltsmoderation. Keine externe Prüfung.

## 9. Performance
In dieser Runde nicht gemessen. Auf Telefonen wurde nie gemessen (Bildrate, Speicher, Akku, Startzeit).

## 10. Balance
Simulationen, keine Menschen. Der einfache Bot, der nur einen Zug vorausschaut, gewinnt 36 von 60 Aufgaben. Er sagt
nichts darüber, wie schwer die übrigen 24 für Menschen sind; jede Aufgabe hat eine nachgespielte Lösung.

## 11. Tests
Voller Lauf auf Commit 6b41278 mit 2000 Zufallsspielen (`TEST_REPORT.md`): Einheiten- und Simulationstests 1227 bestanden,
0 fehlgeschlagen. UI-Prüfung 182 bestanden. Lint bestanden.
Server-Tests 21 von 21, Datenbanktests bestanden, HTTP-Test 14 von 14, Security-Check ohne Befund, Paritätsvektoren unverändert.

## 12. GitHub Actions
Der Lauf für diesen Stand steht am Pull Request. Die Release-Workflows für Android und iOS wurden nie ausgeführt.

## 13. Android
Debug-APK und Debug-AAB erfolgreich gebaut (versionName 0.1.0, targetSdk 36, nur VIBRATE, 16-KB-Ausrichtung), vor den
letzten Korrekturen aus Abschnitt 3. Nicht installiert, kein Release-Schlüssel. Online-Funktionen sind in diesem Build
nicht nutzbar, weil die INTERNET-Berechtigung fehlt.

## 14. iOS
BLOCKED: braucht macOS, Xcode und ein Apple-Entwicklerkonto.

## 15. Backend
Migrationen 0001 bis 0003 und zwei Edge Functions, lokal getestet, nicht deployt. E-Mail-Vorlagen, SMTP und Grants siehe
`BACKEND_SETUP.md`.

## 16. Monetarisierung
Schnittstellen und Test-Provider. Keine echte Werbung, keine Käufe, Season Pass nicht kaufbar.

## 17. Datenschutz
Die ausgelieferte Version nutzt kein Netz. `PRIVACY_POLICY.md` beschreibt nun Name und E-Mail und enthält weiter
Platzhalter, die der Herausgeber ausfüllen muss. Keine Analyse, keine Einwilligungsabfrage dafür.

## 18. Externe Abhängigkeiten
Supabase-Projekt und Freigabe zum Deployen, SMTP, Play-Console- und Apple-Konto, Upload-Schlüssel, Geräte, Impressum,
Kontaktadressen, Paketkennung, Werbenetzwerk, Store-Produkte und Store-Prüfschlüssel.

## 19. Release-Checkliste und verbleibende Aufgaben, nach Priorität
1. Auf zwei Android-Geräten und einem iPhone spielen: Touch, Ton, Vibration, Ränder, Tablet, Bildrate.
2. Spieltests mit Menschen, danach Balance.
3. Upload-Schlüssel erzeugen, Release-Workflow ausführen, AAB testen.
4. Datenschutz- und Supportseite veröffentlichen, Store-Screenshots vom Gerät, Fragebögen.
5. Entscheiden, ob Online-Funktionen in Version 1 sollen; falls ja, gegen ein Testprojekt prüfen.
6. Vor Verkauf: Store-Prüfung, Billing-Plugin, Regel zur Kaufwiederherstellung.

Nicht umgesetzt: Analytics-Einwilligung, Namensmoderation, vom Server vergebene Seeds, Deutsch-Lektorat der langen Texte.

## 20. Bewertung

| Bereich | Note von 10 | Begründung |
|---|---|---|
| Gameplay | 6 | viele Modi und Ziele, Spielspaß ungeprüft |
| Codequalität | 7 | Regeln getrennt und getestet, UI-Dateien groß |
| UI/UX | 6 | lesbar, nur im virtuellen Display gesehen |
| Performance | 5 | auf Geräten nichts gemessen |
| Sicherheit | 7 | gute Grundlagen, keine externe Prüfung |
| Testing | 8 | breite automatische Tests, keine Gerätetests |
| Online-Architektur | 6 | vollständig gebaut, nie gegen den echten Dienst gelaufen |
| Monetarisierung | 3 | Schnittstellen und Kauferfassung, nichts kaufbar |
| Store Readiness | 3 | Konten, Schlüssel, Geräte und Rechtstexte fehlen |
