# Privacy policy / Datenschutzerklärung

Draft for **Pulse Pop** (application id `com.pulsepop.game`). Not legal advice: the publisher must have this text checked and
must publish it at a public URL before the store submission (both stores require a privacy policy URL).

Version of this text: 1.0 (draft). Applies to app version 1.0.0.

## Publisher must fill in

| Field | Value |
|---|---|
| Controller (legal name of person or company) | `<publisher must fill in>` |
| Postal address | `<publisher must fill in>` |
| Contact e-mail for privacy requests | `privacy@<your-domain>` |
| Data protection officer (only if legally required) | `<publisher must fill in or delete this row>` |
| Competent supervisory authority (optional hint) | `<publisher must fill in>` |
| Date of last change | `<publisher must fill in>` |

---

# English

## 1. Short version

The current version of Pulse Pop (1.0.0) works completely offline. **It does not collect, send or share any personal data.**
It has no account, no analytics, no advertising and no purchases, and it does not use the network.

## 2. What is stored on your device

The game saves your progress in one file on your device, in the app's private storage: scores, statistics, settings
(volume, vibration, reduced effects), unlocked looks, coins, quests and achievements. This file never leaves your device. We cannot read it.
You can delete it at any time with "Reset all progress" in Settings, or by uninstalling the game. Your operating system or a cloud backup
that you switched on yourself (for example Android Auto Backup or iCloud device backup) may copy this file; that is controlled by your device settings, not by the game.

## 3. Permissions

The current version asks for no permissions that give access to personal data (no contacts, location, camera, microphone, photos or storage outside the app).
Vibration, if you leave it on, only uses the device's vibration motor.

On Android the game declares two more permissions for the daily reminder, which is off until you switch it on in Settings:
notifications (asked at that moment) and starting after a reboot, so that the reminder is planned again. The reminder is created on your
device and sends nothing. Sharing a result opens the share menu of your system; you choose the receiving app.
The request for a store rating uses the rating dialog of Google Play.

## 4. Children

The game contains no violence, chat, ads or purchases in this version and does not collect data. It is not designed specifically
for children. If online features are added later (section 6), they will be switched off or limited for players below the age of digital consent in their country
unless a parent or guardian has agreed.

## 5. Your rights

Because the current version collects no personal data on our side, there is nothing for us to access, correct or delete. You keep full control
of the local save file as described in section 2. For the future features in section 6 you will have the rights under the GDPR:
access (Art. 15), rectification (Art. 16), erasure (Art. 17), restriction (Art. 18), data portability (Art. 20), objection (Art. 21),
withdrawal of consent at any time with effect for the future (Art. 7(3)), and the right to complain to a data protection supervisory authority (Art. 77).

## 6. Optional features that may be added later

**This section applies only when those features are enabled in a future version. It does not apply to version 1.0.0.**
A feature will be described here and in the store listing before it is released, and the game will stay fully playable offline without any of them.

| Feature | Data involved | Purpose | Legal basis (GDPR) | Recipient / processor | Retention |
|---|---|---|---|---|---|
| Guest account, cloud save, leaderboards, Daily Pulse ranking (details below) | random user id, progress data, submitted scores with their moves, IP address | provide the feature you asked for | Art. 6(1)(b) performance of the service | hosting provider of the backend (`<publisher must fill in>`, for example a managed database host) under a data processing agreement | until you delete the account or ask for deletion; leaderboard entries are removed with the account; server logs `<publisher must fill in>` |
| Rewarded ads | advertising id (if you allow it), IP address, device and app info processed by the ad network; approximate location derived from the IP address | show an optional ad in exchange for an in-game reward | Art. 6(1)(a) consent, asked together with the age before the first ad, players under 16 get no ads, withdrawable in Settings | advertising network `<publisher must fill in>` | according to the ad network's policy, link to be inserted |
| Purchases (for example "remove ads" or a cosmetic pass) | purchase receipt, product id, transaction id | unlock what you bought, prevent fraud, restore purchases | Art. 6(1)(b); Art. 6(1)(f) for fraud prevention | Apple or Google as store operator; our verification server | as long as needed for legal bookkeeping duties (up to 10 years in some countries) |
| Optional analytics | pseudonymous events from an allow-list (game mode, score, number of pulses, chain length, duration, tutorial finished, level result, special stone used). No user id, device id or free text | improve balance and find bugs | Art. 6(1)(a) consent, off by default, switchable in Settings | analytics endpoint `<publisher must fill in>` | `<publisher must fill in>`, suggested 12 months |
| Crash reports (error messages of the game) | script or engine file, line, function, shortened message with quoted values and file paths removed, count, app version, platform; no user or device id; IP address as with any request | fix crashes | Art. 6(1)(a) consent with age question, off by default, players under 16 get none, withdrawable in Settings | hosting provider of the backend | 90 days |

### 6.1 Guest account, cloud save and leaderboards in detail

Nothing is sent until you press a button on the Online page or a "Submit score" button.

- **Sign in as guest** creates an account with a random id. No name, e-mail address or device id is asked for or sent. A sign-in token is
  stored in a separate file on your device, not in your save file.
- **E-mail (optional)** You can add an e-mail address to restore the account on another device. The address is stored by the backend's sign-in
  service and used to send you one-time codes. It is never shown to other players. It is removed when you delete the account.
- **Report a name** Reporting another player's name sends which player you mean and your account id. Reports are kept until the publisher
  has dealt with them, at most as long as both accounts exist.
- **Display name (optional)** You can choose a name of 2 to 20 characters. It is public on the leaderboards, so do not use your real name.
- **Sync progress** sends your progress: scores, statistics, experience, coins, unlocked looks, quests, rewards, achievements, level
  results and the moves of your best runs. Settings, unfinished rounds and purchases are not sent.
- **Submit score** sends the game mode, the score, the list of your moves, the board number or day, and a random id for this run. The server
  replays the moves to check the score and keeps them. It also records when you submitted, to limit how often this can be done (kept up to
  one day, then removed at your next submission).
- **Public:** leaderboards show your display name ("Player-" plus random characters until you choose one), the score, the number of pulses, the time of submission
  and a random public id used for reports. Your moves and your user id are not shown.
- **Opening a leaderboard** contacts the server without your account.
- Like every internet service, the server and its provider see your IP address.
- **Delete account** on the Online page removes the account, the cloud save and your leaderboard entries. The progress on your device stays.
- **Sign out** removes the sign-in from your device only. Without a confirmed e-mail you cannot sign in to the account again, so delete it
  instead if you want its data removed. After uninstalling without deleting, ask the contact below; the publisher may not be able to tell which account was yours.

International transfers: if a recipient is outside the EU/EEA, the publisher must name the safeguard (adequacy decision or standard
contractual clauses) here: `<publisher must fill in>`.
We do not sell personal data, do not profile you for advertising ourselves, and do not use automated decisions with legal effect.

## 7. Changes and contact

If this policy changes materially, the new version is published at the same URL and linked in the app (Settings, Privacy) before it applies.
Questions or requests: `privacy@<your-domain>`.

---

# Deutsch

## 1. Kurzfassung

Die aktuelle Version von Pulse Pop (1.0.0) funktioniert vollständig offline. **Sie erhebt, versendet und teilt keine personenbezogenen Daten.**
Es gibt kein Konto, keine Analyse, keine Werbung und keine Käufe, und das Spiel nutzt das Netzwerk nicht.

## 2. Was auf deinem Gerät gespeichert wird

Das Spiel speichert deinen Fortschritt in einer Datei im privaten Speicher der App auf deinem Gerät: Punktestände, Statistiken, Einstellungen
(Lautstärke, Vibration, reduzierte Effekte), freigeschaltete Looks, Münzen, Aufgaben und Erfolge. Diese Datei verlässt dein Gerät nicht, wir können sie nicht einsehen.
Du kannst sie jederzeit mit „Gesamten Fortschritt zurücksetzen“ in den Einstellungen löschen oder indem du das Spiel deinstallierst. Dein Betriebssystem oder
eine Cloud-Sicherung, die du selbst eingeschaltet hast (zum Beispiel Android-Auto-Backup oder die iCloud-Gerätesicherung), kann diese Datei mitsichern. Das
bestimmen deine Geräteeinstellungen, nicht das Spiel.

## 3. Berechtigungen

Die aktuelle Version fragt keine Berechtigungen an, die Zugriff auf personenbezogene Daten geben (keine Kontakte, kein Standort, keine Kamera, kein Mikrofon, keine Fotos,
kein Speicher außerhalb der App). Die Vibration nutzt, wenn du sie eingeschaltet lässt, nur den Vibrationsmotor des Geräts.

Unter Android meldet das Spiel zwei weitere Berechtigungen für die tägliche Erinnerung an, die ausgeschaltet ist, bis du sie in den Einstellungen
einschaltest: Benachrichtigungen (Abfrage in diesem Moment) und Start nach einem Neustart, damit die Erinnerung wieder geplant wird. Die
Erinnerung entsteht auf deinem Gerät und versendet nichts. „Ergebnis teilen“ öffnet das Teilen-Menü deines Systems, die Empfänger-App wählst du.
Die Bitte um eine Bewertung nutzt den Bewertungsdialog von Google Play.

## 4. Kinder

Das Spiel enthält in dieser Version weder Gewalt noch Chat, Werbung oder Käufe und erhebt keine Daten. Es ist nicht speziell für Kinder gemacht. Falls später
Online-Funktionen hinzukommen (Abschnitt 6), werden sie für Spielerinnen und Spieler unterhalb des digitalen Einwilligungsalters ihres Landes abgeschaltet oder eingeschränkt,
sofern kein Elternteil beziehungsweise keine sorgeberechtigte Person zugestimmt hat.

## 5. Deine Rechte

Da die aktuelle Version bei uns keine personenbezogenen Daten erhebt, gibt es nichts, was wir auskunftsweise herausgeben, berichtigen oder löschen könnten. Die lokale
Speicherdatei hast du, wie in Abschnitt 2 beschrieben, selbst vollständig unter Kontrolle. Für die möglichen künftigen Funktionen in Abschnitt 6 hast du die Rechte nach der DSGVO:
Auskunft (Art. 15), Berichtigung (Art. 16), Löschung (Art. 17), Einschränkung der Verarbeitung (Art. 18), Datenübertragbarkeit (Art. 20), Widerspruch (Art. 21),
Widerruf einer Einwilligung jederzeit mit Wirkung für die Zukunft (Art. 7 Abs. 3) und das Recht, dich bei einer Datenschutz-Aufsichtsbehörde zu beschweren (Art. 77).

## 6. Optionale Funktionen, die später hinzukommen können

**Dieser Abschnitt gilt nur, wenn diese Funktionen in einer späteren Version aktiviert sind. Er gilt nicht für Version 1.0.0.**
Jede Funktion wird hier und in der Store-Beschreibung beschrieben, bevor sie erscheint, und das Spiel bleibt ohne sie vollständig offline spielbar.

| Funktion | Betroffene Daten | Zweck | Rechtsgrundlage (DSGVO) | Empfänger / Auftragsverarbeiter | Speicherdauer |
|---|---|---|---|---|---|
| Gastkonto, Cloud-Speicherstand, Bestenlisten, Daily-Pulse-Rangliste (Einzelheiten unten) | zufällige Nutzerkennung, Fortschrittsdaten, eingereichte Punktestände mit ihren Zügen, IP-Adresse | die von dir gewünschte Funktion bereitstellen | Art. 6 Abs. 1 lit. b (Vertragserfüllung) | Hosting-Anbieter des Backends (`<Herausgeber ergänzen>`, zum Beispiel ein verwalteter Datenbank-Dienst) mit Auftragsverarbeitungsvertrag | bis du das Konto löschst oder die Löschung verlangst; Bestenlisten-Einträge werden mit dem Konto entfernt; Server-Protokolle `<Herausgeber ergänzen>` |
| Belohnungs-Werbung | Werbe-ID (wenn du es erlaubst), IP-Adresse, Geräte- und App-Angaben, die das Werbenetzwerk verarbeitet; aus der IP-Adresse abgeleiteter ungefährer Standort | optionale Anzeige gegen eine Belohnung im Spiel | Art. 6 Abs. 1 lit. a (Einwilligung), vor der ersten Anzeige zusammen mit dem Alter abgefragt, unter 16 keine Werbung, in den Einstellungen widerrufbar | Werbenetzwerk `<Herausgeber ergänzen>` | nach den Vorgaben des Werbenetzwerks, Link ergänzen |
| Käufe (zum Beispiel „Werbung entfernen“ oder ein Kosmetik-Pass) | Kaufbeleg, Produktkennung, Transaktionskennung | Gekauftes freischalten, Missbrauch verhindern, Käufe wiederherstellen | Art. 6 Abs. 1 lit. b; Art. 6 Abs. 1 lit. f zur Betrugsvermeidung | Apple oder Google als Store-Betreiber; unser Prüfserver | solange es für gesetzliche Aufbewahrungspflichten nötig ist (in manchen Ländern bis zu 10 Jahre) |
| Optionale Analyse | pseudonyme Ereignisse aus einer festen Liste (Spielmodus, Punktzahl, Anzahl Pulse, Kettenlänge, Dauer, Tutorial beendet, Level-Ergebnis, genutzter Spezialstein). Keine Nutzer- oder Gerätekennung, kein Freitext | Balance verbessern und Fehler finden | Art. 6 Abs. 1 lit. a (Einwilligung), standardmäßig aus, in den Einstellungen schaltbar | Analyse-Endpunkt `<Herausgeber ergänzen>` | `<Herausgeber ergänzen>`, empfohlen 12 Monate |
| Absturz- oder Fehlerberichte (falls ergänzt) | Gerätemodell, Betriebssystem- und App-Version, Stacktrace | Abstürze beheben | Art. 6 Abs. 1 lit. f (berechtigtes Interesse), bei enthaltener Kennung Einwilligung | `<Herausgeber ergänzen>` | `<Herausgeber ergänzen>` |

### 6.1 Gastkonto, Cloud-Speicherstand und Bestenlisten im Einzelnen

Es wird nichts gesendet, bevor du auf der Online-Seite eine Schaltfläche oder „Punkte einreichen“ drückst.

- **Als Gast anmelden** legt ein Konto mit zufälliger Kennung an. Es werden weder Name noch E-Mail-Adresse oder Gerätekennung abgefragt oder
  gesendet. Ein Anmelde-Token wird in einer eigenen Datei auf deinem Gerät gespeichert, nicht in der Speicherdatei.
- **E-Mail (freiwillig)** Du kannst eine E-Mail-Adresse hinterlegen, um das Konto auf einem anderen Gerät wiederherzustellen. Der Anmeldedienst
  des Backends speichert sie und schickt dir darüber Einmalcodes. Andere Spieler sehen sie nicht. Beim Löschen des Kontos wird sie entfernt.
- **Name melden** Wenn du den Namen eines anderen Spielers meldest, werden gesendet: welcher Spieler gemeint ist und deine Kontokennung. Meldungen
  bleiben gespeichert, bis der Herausgeber sie bearbeitet hat, höchstens solange beide Konten bestehen.
- **Anzeigename (freiwillig)** Du kannst einen Namen mit 2 bis 20 Zeichen wählen. Er ist in den Bestenlisten öffentlich, verwende also nicht
  deinen echten Namen.
- **Fortschritt synchronisieren** sendet deinen Fortschritt: Punktestände, Statistiken, Erfahrung, Münzen, freigeschaltete Looks, Aufträge,
  Belohnungen, Erfolge, Level-Ergebnisse und die Züge deiner besten Runden. Einstellungen, unterbrochene Runden und Käufe werden nicht gesendet.
- **Punkte einreichen** sendet Spielmodus, Punktzahl, die Liste deiner Züge, die Brettnummer oder den Tag und eine zufällige Kennung der Runde.
  Der Server spielt die Züge zur Prüfung nach und speichert sie. Er merkt sich auch den Zeitpunkt der Einreichung, um die Häufigkeit zu
  begrenzen (höchstens einen Tag, gelöscht bei deiner nächsten Einreichung).
- **Öffentlich:** Bestenlisten zeigen deinen Anzeigenamen („Player-“ mit zufälligen Zeichen, bis du einen wählst), die Punktzahl, die Anzahl der Pulse, den Zeitpunkt
  der Einreichung und eine zufällige öffentliche Kennung für Meldungen. Deine Züge und deine Nutzerkennung werden nicht angezeigt.
- **Eine Bestenliste öffnen** kontaktiert den Server ohne dein Konto.
- Wie bei jedem Internetdienst sehen der Server und sein Anbieter deine IP-Adresse.
- **Konto löschen** auf der Online-Seite entfernt das Konto, den Cloud-Speicherstand und deine Bestenlisten-Einträge. Der Fortschritt auf deinem
  Gerät bleibt.
- **Abmelden** entfernt nur die Anmeldung von deinem Gerät. Ohne bestätigte E-Mail kann man sich in das Konto nicht erneut anmelden; lösche es
  deshalb, wenn seine Daten entfernt werden sollen. Nach einer Deinstallation ohne Löschung wende dich an den Kontakt unten; der Herausgeber kann dein Konto unter
  Umständen nicht zuordnen.

Datenübermittlung in Drittländer: Hat ein Empfänger seinen Sitz außerhalb der EU/des EWR, muss der Herausgeber hier die Garantie nennen (Angemessenheitsbeschluss oder
Standardvertragsklauseln): `<Herausgeber ergänzen>`.
Wir verkaufen keine personenbezogenen Daten, erstellen selbst keine Werbeprofile und treffen keine automatisierten Entscheidungen mit rechtlicher Wirkung.

## 7. Änderungen und Kontakt

Ändert sich diese Erklärung wesentlich, wird die neue Fassung unter derselben Adresse veröffentlicht und in der App (Einstellungen, Datenschutz) verlinkt, bevor sie gilt.
Fragen und Anliegen: `privacy@<your-domain>`.

## Publisher checklist (not part of the published text)

- [ ] Fill in every `<publisher must fill in>` / `<Herausgeber ergänzen>` placeholder and the table at the top; remove this checklist.
- [ ] Publish at a public HTTPS URL; enter it in Play Console (Data safety / App content) and App Store Connect (Privacy Policy URL).
- [ ] Make sure the in-app Privacy text (`scripts/data/help_texts.gd`, constant `PRIVACY`) matches this text.
- [ ] When any section 6 feature is switched on: update this text first, update the Data safety form and the Apple privacy label, add a consent screen, then release.
- [ ] Ads and analytics have a consent screen with an age question (under 16: both stay off). The online features have NO age check yet although
  section 4 promises one: add it before shipping them, and confirm the server log and backup retention with the hosting provider.
- [ ] Imprint (Impressum) is required for German publishers on the support or marketing website; it is not part of this file.
