# Store listing (draft, not published)

Texts for Google Play and the Apple App Store, in English and German. They describe only what the **current build** does.
Features that are still being added sit in a clearly marked block and must not be used until they are confirmed.
Limits were taken from the official pages listed in `store/README.md` (read 2026-12-14). Counted lengths are in
"Length check" at the end; the snippet there re-checks every field directly from this file.

Placeholders the publisher must fill in: developer name, support URL, privacy policy URL, marketing URL (optional).
Application id stays `com.pulsepop.game` unless the publisher changes it (see `docs/VERSIONING.md`).

## 1. English (en-US)

### Title and subtitle
<!-- field: en.play_title limit=30 unit=chars -->
```
Pulse Pop: Chain Puzzle
```
<!-- field: en.apple_name limit=30 unit=chars -->
```
Pulse Pop
```
<!-- field: en.apple_subtitle limit=30 unit=chars -->
```
One tap. A chain reaction.
```

### Short description (Google Play, max 80)
<!-- field: en.short limit=80 unit=chars -->
```
Tap, pulse, pop: match neon stones and set off chain reactions. Plays offline.
```

### Promotional text (Apple, max 170)
<!-- field: en.promo limit=170 unit=chars -->
```
Tap, pulse, pop. Build a chain reaction, take on the daily board and unlock new looks as you play. No ads, no purchases, no account.
```

### Full description (max 4000, both stores)
<!-- field: en.full limit=4000 unit=chars -->
```
Tap a cell and send out a pulse. Every stone in reach slides towards it, groups of three or more matching stones pop, and the gaps pull their neighbours in, which can set off a chain reaction. Longer chains score more and win back pulses.

MODES
• Classic: a limited number of pulses, chase your high score
• Daily Pulse: the same board for everyone each day, build a streak
• Time Attack: 60 seconds on the clock, chains add time
• Endless: the longer you last, the more colours and stones appear
• 50 Challenges: hand-made goals with up to three stars each

SPECIAL STONES
Bombs, row and column clearers, multipliers, colour-changing chameleons and magnets turn a good move into a great one.

PLAY YOUR WAY
• A short tutorial, one undo per round and a free hint
• Every colour has its own shape, so you never have to rely on colour alone
• Daily quests, achievements, levels and seasons
• Unlock colour themes, stone skins, backgrounds and pulse effects by playing and with coins you earn in the game
• Statistics for every mode
• Music and sound effects with separate volume, vibration, and a reduced-effects mode that saves battery

FAIR AND PRIVATE
Free to play, works fully offline, no account needed. This version contains no ads and no purchases, and it collects no data.
```

### What's new in 1.0.0
<!-- field: en.whatsnew limit=500 unit=chars -->
```
First release of Pulse Pop. Five game modes, special stones, daily quests, achievements and unlockable looks. Plays fully offline, with no ads and no account.
```
(Apple does not show "What's New" for a first version. Google Play's limit for release notes was not verified, see `store/README.md`; the text is kept under 500 characters.)

### Keywords (Apple, max 100 bytes)
<!-- field: en.keywords limit=100 unit=bytes -->
```
puzzle,chain reaction,combo,match,casual,offline,daily,neon,brain,relaxing,colors,stones,logic
```
The app name and subtitle are indexed automatically, so "pulse", "pop" and "chain reaction" do not need repeating. Avoid other apps' names.

## 2. Deutsch (de-DE)

### Titel und Untertitel
<!-- field: de.play_title limit=30 unit=chars -->
```
Pulse Pop: Ketten-Puzzle
```
<!-- field: de.apple_name limit=30 unit=chars -->
```
Pulse Pop
```
<!-- field: de.apple_subtitle limit=30 unit=chars -->
```
Ein Tipp. Eine Kettenreaktion.
```

### Kurzbeschreibung (Google Play, max. 80)
<!-- field: de.short limit=80 unit=chars -->
```
Tippen, Puls senden, Steine platzen lassen und Ketten auslösen. Läuft offline.
```

### Werbetext (Apple, max. 170)
<!-- field: de.promo limit=170 unit=chars -->
```
Tippen, pulsen, platzen lassen. Löse Kettenreaktionen aus, spiele das Tagesfeld und schalte neue Looks frei. Keine Werbung, keine Käufe, kein Konto.
```

### Beschreibung (max. 4000)
<!-- field: de.full limit=4000 unit=chars -->
```
Tippe auf ein Feld und sende einen Puls aus. Alle Steine in Reichweite rutschen darauf zu, Gruppen aus drei oder mehr gleichen Steinen platzen, und die entstandenen Lücken ziehen ihre Nachbarn nach. Das kann eine Kettenreaktion auslösen. Je länger die Kette, desto mehr Punkte, und du bekommst Pulse zurück.

SPIELMODI
• Classic: begrenzte Pulse, jage deinen Highscore
• Daily Pulse: jeden Tag dasselbe Spielfeld für alle, baue eine Serie auf
• Time Attack: 60 Sekunden Zeit, Ketten bringen zusätzliche Sekunden
• Endless: je länger du durchhältst, desto mehr Farben und Steine kommen ins Spiel
• 50 Challenges: handgebaute Ziele mit bis zu drei Sternen

SPEZIALSTEINE
Bomben, Zeilen- und Spaltenräumer, Multiplikatoren, Farbwechsler (Chamäleons) und Magnete machen aus einem guten Zug einen richtig guten.

SPIEL, WIE DU MAGST
• Kurzes Tutorial, ein Rückgängig pro Runde und ein kostenloser Tipp
• Jede Farbe hat ihre eigene Form, du musst dich also nie allein auf Farben verlassen
• Tägliche Aufgaben, Erfolge, Level und Saisons
• Schalte Farbthemen, Stein-Designs, Hintergründe und Puls-Effekte durch Spielen frei oder mit Münzen, die du im Spiel verdienst
• Statistiken zu jedem Modus
• Musik und Soundeffekte mit getrennter Lautstärke, Vibration und ein Sparmodus mit weniger Effekten, der den Akku schont

FAIR UND PRIVAT
Kostenlos spielbar, komplett offline, kein Konto nötig. Diese Version enthält weder Werbung noch Käufe und sammelt keine Daten.
```

### Neuerungen in 1.0.0
<!-- field: de.whatsnew limit=500 unit=chars -->
```
Erste Version von Pulse Pop. Fünf Spielmodi, Spezialsteine, tägliche Aufgaben, Erfolge und freischaltbare Looks. Läuft komplett offline, ohne Werbung und ohne Konto.
```

### Schlüsselwörter (Apple, max. 100 Bytes)
<!-- field: de.keywords limit=100 unit=bytes -->
```
Puzzle,Kettenreaktion,Combo,Knobeln,Gelegenheitsspiel,Offline,Täglich,Neon,Denkspiel,Logik,Steine
```
Umlaute zählen bei Apple mehr als ein Byte, deshalb wird hier in Bytes gezählt.

## 3. Include only after the lead confirms in docs/CLAUDE_PROGRESS.md

Do not publish these lines until the matching feature is confirmed as finished and tested in the build that is uploaded.
Take the exact behaviour of each new stone from the final `docs/GAMEPLAY_RULES.md`; this draft intentionally does not describe
mechanics that are not written down yet.

| Feature | EN line for the description | DE line for the description |
|---|---|---|
| Five more special stones: Prism, Nova, Time, Freeze, Gravity | `Five more special stones (Prism, Nova, Time, Freeze and Gravity) change how the board moves.` | `Fünf weitere Spezialsteine (Prisma, Nova, Zeit, Frost und Schwerkraft) verändern, wie sich das Spielfeld bewegt.` |
| Zen and Survival modes | `Zen for relaxed play without pressure, Survival for a harder test.` | `Zen zum entspannten Spielen ohne Druck, Survival für alle, die es härter mögen.` |
| English and German | `Available in English and German.` | `Auf Deutsch und Englisch spielbar.` |
| Colour-blind and reduced-motion options | `Colour-blind options and a reduced-motion setting.` | `Optionen für Farbsehschwäche und eine Einstellung für weniger Bewegung.` |

If they are added, bump the mode count in the short text (for example "Five game modes" becomes "Seven game modes"), update the
screenshot set and re-run the length check below. Store the German stone names exactly as the in-game German text calls them.

## 4. Category suggestions

| Store | Suggestion |
|---|---|
| Google Play | Type: Game. Category: Puzzle. Tags: pick from the offered list (for example Puzzle, Casual, Offline, Single player). |
| Apple App Store | Primary category: Games, subcategories Puzzle and Casual. Secondary category: leave empty or choose another Games subcategory; do not choose a misleading category. |
| Content rights | The game draws all graphics in code and synthesises all sounds; no third-party content. The publisher confirms this before ticking the box. |

## 5. Age rating questionnaire (current build)

The questionnaires change over time and were **not** re-read from the official pages in this session; answer each question
truthfully for the build that is submitted. Answers for the current build:

| Topic | Answer | Why |
|---|---|---|
| Violence (cartoon, fantasy, realistic, graphic) | None | abstract shapes popping, no characters |
| Sexual content or nudity | None | |
| Profanity or crude humour | None | no text beyond UI |
| Horror or fear themes | None | |
| Alcohol, tobacco, drugs | None | |
| Gambling, simulated gambling, contests | None | coins are earned by playing, cannot be bought, no randomised paid rewards |
| Medical or treatment information | None | |
| User-generated content, chat, messaging | None | no online features in this build |
| Unrestricted web access | No | no browser, no links opened by the game |
| Shares location or personal data | No | |
| Advertising | No | ads are planned, not active |
| In-app purchases | No | planned, not active |
| Expected result | Apple 4+. IARC: expected lowest rating of each region (for example PEGI 3, ESRB Everyone, USK 0). The final rating is computed by the store; do not promise it in the listing. | |

When rewarded ads or purchases are switched on, answer "Advertising: Yes" and "In-app purchases: Yes" and re-submit the
questionnaire. Do not target the Kids / Families programs: the optional ad and analytics plans below are not designed for them.

## 6. Content declarations

### Google Play Data safety form, current build
| Question | Answer |
|---|---|
| Does the app collect or share any of the required user data types? | **No** |
| Is all data encrypted in transit? | Not applicable, nothing is transmitted |
| Can users request that data is deleted? | Not applicable; local progress is deleted in Settings ("Reset all progress") or by uninstalling |
| Ads declaration | App contains ads: **No** |
| Declared permissions | none that need justification. The publisher must confirm in the exported manifest that no `INTERNET` permission is merged in (Godot adds it only when the export option is enabled; check `export_presets.cfg` after the export step) |
| Privacy policy URL | required: publish `docs/PRIVACY_POLICY.md` as a web page and enter the URL |

### Google Play Data safety form, future online/ads build (applies only when those features are enabled)
| Item | Expected answer, to be confirmed against the final SDKs |
|---|---|
| Data collected | Device or other IDs (advertising ID, if the ad SDK reads it), app interactions and diagnostics only if the player opts in to analytics, optional account data (e-mail or an anonymous user id) if cloud save or leaderboards are enabled, purchase history if purchases are enabled |
| Data shared | With the ad network (advertising ID, coarse location derived from IP by the SDK) if rewarded ads are enabled; list the exact SDK |
| Purpose | Advertising or marketing, analytics (opt-in), app functionality (cloud save, leaderboards), fraud prevention |
| Optional or required | All optional; the game stays playable offline without them |
| Encryption in transit | Yes (HTTPS) |
| Deletion | In-app deletion request plus a web link; see `docs/SUPPORT.md` |
| Ads declaration | App contains ads: **Yes** |
| Apple privacy nutrition label | Current build: "Data Not Collected". Future: Identifiers, Usage Data, Diagnostics, Purchases as applicable, plus App Tracking Transparency prompt if the ad SDK tracks across apps |

## 7. Screenshot concept (8 scenes)

All captures come from the real game (`tests/shots.gd`), portrait. Google Play allows 2 to 8 phone screenshots, Apple up to 10.
The first three carry the sale: they are visible without scrolling. Add the caption texts in a separate editing step.

| # | Scene to capture | Caption EN | Caption DE |
|---|---|---|---|
| 1 | Classic board mid-chain, several stones popping, chain counter visible | One tap. A chain reaction. | Ein Tipp. Eine Kettenreaktion. |
| 2 | The moment right after a tap: pulse rings leaving the tapped cell, stones sliding | Send a pulse, stones slide in | Puls senden, Steine rutschen nach |
| 3 | Board with several special stones (bomb, arrows, multiplier, magnet) | Special stones change everything | Spezialsteine ändern alles |
| 4 | Daily Pulse screen with streak | A new board every day | Jeden Tag ein neues Spielfeld |
| 5 | 50 Challenges level map with stars | 50 hand-made challenges | 50 handgebaute Herausforderungen |
| 6 | Time Attack with the clock and a big chain | Beat the clock | Schlag die Uhr |
| 7 | Looks / cosmetics screen with themes and skins | Earn new looks by playing | Neue Looks durch Spielen |
| 8 | Rewards screen with daily quests and season | Daily quests and seasons | Tägliche Aufgaben und Saisons |

Rules: no device frames (Google Play advises against them), no ranking claims, no fake UI. Colour-blind friendly shapes can be
featured in scene 1 by capturing a board where each colour's shape is clearly visible. If Zen, Survival or the new stones are
confirmed (section 3), replace scene 6 or 8 with them.

## 8. Internal notes

Planned, **not** available in the current build, so not mentioned in any store text above:
online leaderboards and cloud save (optional, needs a configured backend, see `scripts/services/online_service.gd`), rewarded
ads (`scripts/services/ad_service.gd`, default provider shows nothing), purchases such as "remove ads" and a cosmetic season pass
(`scripts/services/purchase_service.gd`, product ids are placeholders), opt-in analytics (`scripts/services/analytics.gd`,
no endpoint configured). No ratings, rankings or reviews may be quoted. The game's own About text uses the line
"One tap. One pulse. A chain reaction." as its tagline; the store subtitles are shortened to fit 30 characters.

## 9. Length check

Run from the repository root. It reads every `<!-- field: ... -->` block above, counts characters (Google Play, Apple name,
subtitle, promotional text, description) or UTF-8 bytes (Apple keywords) and exits non-zero if a limit is exceeded.

```python
import re, sys
text = open("docs/STORE_LISTING.md", encoding="utf-8").read()
fence = "`" * 3
pat = re.compile(r"<!-- field: (\S+) limit=(\d+) unit=(chars|bytes) -->\n" + fence + r"\n(.*?)\n" + fence, re.S)
bad = 0
for name, limit, unit, body in pat.findall(text):
    n = len(body) if unit == "chars" else len(body.encode("utf-8"))
    ok = n <= int(limit)
    bad += not ok
    print(f"{name:18} {n:5} / {limit:<5} {unit:5} {'ok' if ok else 'TOO LONG'}")
sys.exit(1 if bad else 0)
```

Result of the last run (2026-12-14): exit code 0, all fields within their limits:

```
en.play_title         23 / 30    chars ok
en.apple_name          9 / 30    chars ok
en.apple_subtitle     26 / 30    chars ok
en.short              78 / 80    chars ok
en.promo             132 / 170   chars ok
en.full             1279 / 4000  chars ok
en.whatsnew          158 / 500   chars ok
en.keywords           94 / 100   bytes ok
de.play_title         24 / 30    chars ok
de.apple_name          9 / 30    chars ok
de.apple_subtitle     30 / 30    chars ok
de.short              78 / 80    chars ok
de.promo             148 / 170   chars ok
de.full             1455 / 4000  chars ok
de.whatsnew          165 / 500   chars ok
de.keywords           98 / 100   bytes ok
```
