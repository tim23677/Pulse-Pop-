# Aufgaben, die nur der Herausgeber erledigen kann

## Für jede Veröffentlichung
- Endgültige App-Kennung statt `com.pulsepop.game` wählen und in `export_presets.cfg` eintragen (beide Android-Presets und iOS `bundle_identifier`).
- Google-Play-Entwicklerkonto anlegen. Persönliche Konten, die nach dem 13. November 2023 erstellt wurden, brauchen vor der Produktion einen geschlossenen Test mit mindestens 12 Testern über 14 Tage am Stück ([Play-Console-Hilfe](https://support.google.com/googleplay/android-developer/answer/14151465)).
- Upload-Schlüssel erzeugen, sicher aufbewahren und als GitHub-Secrets `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_USER`, `ANDROID_KEYSTORE_PASSWORD` hinterlegen. Nie ins Repository.
- Platzhalter in `PRIVACY_POLICY.md`, `SUPPORT.md` und `STORE_LISTING.md` ausfüllen (Name, Kontakt, Adressen) und Datenschutz- und Supportseite veröffentlichen.
- Altersfreigabe und Datensicherheitsangaben in den Store-Konsolen beantworten.
- Screenshots und Feature-Grafik von echten Geräten erstellen.
- Lizenz für das Repository festlegen.

## Vor der Veröffentlichung von Paket 5
- Spanische und französische Texte von Muttersprachlern prüfen lassen (`tools/translations_es_fr.tsv`).
- Datensicherheitsangaben um Absturzberichte ergänzen, wenn ein Server eingerichtet wird.

## Für iOS
- Teilen mit Bild, Erinnerung und Bewertungsfrage brauchen noch ein natives Plugin.
- Apple-Developer-Konto, Mac mit Xcode, Bundle-ID, Signierzertifikat und Provisioning-Profil.

## Für Online-Funktionen (nur wenn gewünscht)
- Eigenes Supabase-Projekt, anonyme Anmeldung aktivieren, Migrationen 0001 bis 0007 anwenden, die Funktionen `submit-score`, `verify-purchase` und `crash-report` (mit `--no-verify-jwt`) deployen (`BACKEND_SETUP.md`). Migrationen, Funktionen und Spiel gehören zusammen.
- E-Mail-Vorlagen und SMTP für die Kontowiederherstellung einrichten.
- Gemeldete Namen regelmäßig prüfen (Tabelle `name_reports`).
- Altersregel für die Online-Funktionen entscheiden, es gibt dort noch keine Altersabfrage.
- INTERNET-Berechtigung für Android einschalten und den Datenschutztext im Spiel anpassen.

## Für Werbung und Käufe (nur wenn gewünscht)
- Konto bei einem Werbenetzwerk und dessen Godot-Plugin auswählen.
- Store-Produkte anlegen und ein Billing-Plugin auswählen. Google-Käufe müssen innerhalb von drei Tagen bestätigt werden.
- Geheimnisse für die Kaufprüfung im Supabase-Projekt setzen: `GOOGLE_PLAY_PACKAGE`, `GOOGLE_PLAY_SERVICE_ACCOUNT`, `APPLE_BUNDLE_ID`, `APPLE_ISSUER_ID`, `APPLE_KEY_ID`, `APPLE_PRIVATE_KEY`.
