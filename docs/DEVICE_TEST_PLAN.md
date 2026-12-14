# Testplan für echte Geräte

Mindestens drei Geräte: ein schwaches Android-Telefon (2 bis 3 GB Arbeitsspeicher), ein Android-Telefon mit Notch oder Kameraloch und Gestennavigation, ein Tablet. Für iOS zusätzlich ein iPhone. Je Lauf Gerät, Betriebssystem, Commit und Ergebnis notieren.

| Nr | Prüfung | Erwartung |
|---|---|---|
| 1 | Menü, Spiel, Pause, Ergebnis auf dem Notch-Gerät ansehen | Nichts liegt unter Kameraloch, Statusleiste oder Gestenleiste |
| 2 | Zurück-Taste und Zurück-Geste in Runde, Pause, Unterseite, Menü | Runde pausiert und läuft weiter, Unterseite führt zurück |
| 3 | Während einer Runde anrufen lassen, App wechseln, Bildschirm sperren, App beenden | Runde und Punkte bleiben erhalten, Zeitrennen läuft im Hintergrund nicht ab |
| 4 | Menü- und Spielmusik, Effekte, getrennte Regler, Stummschalter | Beide Schleifen ohne Knacksen, Regler wirken einzeln |
| 5 | Vibration an und aus | Nur bei eingeschalteter Einstellung |
| 6 | 20 Minuten spielen, Akkuanzeige und Wärme notieren | Kein auffälliger Verbrauch, keine Drosselung |
| 7 | Schwaches Gerät: Startzeit, Kette mit vielen Steinen, Tipp-Knopf | Start unter 3 Sekunden, keine sichtbaren Ruckler, Tipp ohne spürbare Pause |
| 8 | Splash antippen | Menü erscheint sofort |
| 9 | Sprache Deutsch und größte Schrift: alle Seiten, Pause, Ergebnis | Alle Knöpfe erreichbar, nichts abgeschnitten |
| 10 | Levelkarte durchscrollen | Flüssig, Scrollen startet kein Level |
| 11 | Datum um Mitternacht UTC überschreiten (1 oder 2 Uhr in Deutschland) | Neues Daily, Serie zählt richtig, angezeigte Uhrzeit stimmt |
| 12 | Alte Version installieren, spielen, Update darüber installieren | Spielstand bleibt erhalten |
| 13 | Ergebnis teilen (Android): an Messenger und E-Mail senden | Text mit Duellcode und Bild kommen an |
| 14 | Duellcode auf einem zweiten Gerät einfügen | Dasselbe Brett, Zielpunktzahl angezeigt, Rekorde unverändert |
| 15 | Erinnerung einschalten (Android 13 und neuer), neu starten, 18 Uhr abwarten | Berechtigungsfrage, eine Benachrichtigung, keine nach gespieltem Daily |
| 16 | Release-Build über den internen Test von Google Play, nach 10 Runden neuen Rekord erzielen | Bewertungsdialog kann erscheinen, Spiel läuft weiter |
| 17 | Spanisch und Französisch mit größter Schrift durch alle Seiten | Nichts abgeschnitten |
