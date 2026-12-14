> Historischer Stand. Aktuell gelten ULTIMATE_FINAL_AUDIT.md, KNOWN_LIMITATIONS.md und TEST_REPORT.md.

# Offene Aufgaben

Nicht umgesetzt oder nicht nachweisbar, mit dem Grund.

| Bereich | Aufgabe | Grund |
|---------|---------|-------|
| Backend | Supabase-Migration 0002, Edge-Funktion mit Wiederholung des `tap_log`, TypeScript-Port der Regeln, Paritätstests | Nicht begonnen. Kein Supabase-Projekt und keine Zugangsdaten vorhanden, ohne Docker lässt sich lokal nichts starten |
| Online | Anmeldung, Cloud-Speicherstand, globale Bestenlisten, Konto löschen | Hängt vom Backend ab |
| Käufe | Kauf-Belege serverseitig prüfen, Store-Produkte anlegen | Braucht Store-Konten; es gibt keine Käufe in dieser Version |
| Werbung | Belohnungswerbung nach vollständigem Ansehen | Braucht Werbenetzwerk-Konto; keine Werbung in dieser Version |
| iOS | Build und Signierung | Braucht macOS und Apple-Konto, Workflow ungetestet |
| Android | Signierter Release-Build mit eigenem Schlüssel, Test auf Geräten | Der vorhandene AAB ist mit einem Wegwerf-Schlüssel signiert und lief auf keinem Gerät |
| Store | Screenshots vom Gerät, Altersfreigabe, Datensicherheitsangaben, Support-Kontakt | Brauchen Konsole und Gerät, Kontakt trägt der Herausgeber ein |
| Leistung | Bildraten und Akku auf echten Geräten | Nur Desktop-Läufe ohne GPU möglich |
| Spiel | Zug-Vorschau, Aufstiegsanimation, Erfolgsfortschritt, Saison- und Auftragsansicht, Shop | Nicht umgesetzt |
| Sprache | Prüfung der deutschen Texte durch Muttersprachler | Nicht erfolgt |
