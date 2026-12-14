> Historischer Stand. Aktuell gelten ULTIMATE_FINAL_AUDIT.md, KNOWN_LIMITATIONS.md und TEST_REPORT.md.

# Release-Checkliste

Erledigt und nachgewiesen: Tests und Lint grün (`docs/FINAL_TEST_REPORT.md`), Debug-APK und Test-AAB lokal gebaut, Icons und Store-Texte vorhanden, Datenschutztext vorhanden, keine Geheimnisse im Repository (`tools/security_check.sh`).

Offen vor einer Veröffentlichung: eigener Signierschlüssel, Test auf mindestens einem Android-Gerät, Support-Kontakt eintragen, Store-Screenshots vom Gerät, Altersfreigabe und Datensicherheit ausfüllen, deutsche Texte prüfen lassen, Version in `export_presets.cfg` an `docs/VERSIONING.md` angleichen.

Das Spiel ist ein spielbarer Offline-Stand. Online-Funktionen, Käufe und Werbung fehlen und sind keine Voraussetzung für einen ersten Release als Gratisspiel ohne diese Funktionen.
