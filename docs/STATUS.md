# Stand

Der Stand ist auf vier Dokumente verteilt, ältere Prüfberichte wurden entfernt (sie stehen in der Git-Historie).

| Frage | Dokument |
|---|---|
| Was ist nicht gebaut oder nicht geprüft? | `KNOWN_LIMITATIONS.md` |
| Welche Tests liefen zuletzt, auf welchem Commit? | `TEST_REPORT.md` (wird von `tools/run_all_tests.sh` geschrieben) |
| Was kann nur der Herausgeber erledigen? | `OWNER_TODO.md` |
| Was muss vor einer Veröffentlichung geprüft sein? | `RELEASE_CHECKLIST.md`, `DEVICE_TEST_PLAN.md`, `PLAYTEST_PLAN.md` |

Kurz: Das Spiel läuft offline und ist automatisch getestet, aber auf keinem Gerät geprüft. Der Online-Teil (Supabase),
Werbung und Käufe sind nicht deployt oder nicht angebunden.
