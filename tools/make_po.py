#!/usr/bin/env python3
"""Writes locales/de.po from the table below. The English text is the message id, so the game works without any
translation file. Run `python3 tools/make_po.py` after editing the table, then `godot --headless --import`."""
import sys, pathlib

D = {}
def add(en, de): D[en] = de

# ---- menu, navigation, generic ----
for en, de in [
 ("PLAY","SPIELEN"),("   best %d","   Rekord %d"),("   streak %d","   Serie %d"),("RESUME","WEITER"),("RESUME ROUND","RUNDE FORTSETZEN"),
 ("Classic","Klassisch"),("CLASSIC","KLASSISCH"),("Time Attack","Zeitrennen"),("TIME ATTACK","ZEITRENNEN"),
 ("Endless","Endlos"),("ENDLESS","ENDLOS"),("Zen","Zen"),("Survival","Überleben"),("Boss","Boss"),("Challenge","Aufgabe"),
 ("Challenges","Aufgaben"),("CHALLENGES","AUFGABEN"),("CHALLENGE %s","AUFGABE %s"),("CHALLENGE COMPLETE","AUFGABE GESCHAFFT"),
 ("Daily Pulse","Tagespuls"),("DAILY PULSE","TAGESPULS"),("Profile","Profil"),("PROFILE","PROFIL"),("Looks","Aussehen"),("LOOKS","AUSSEHEN"),
 ("Trophies","Trophäen"),("TROPHIES","TROPHÄEN"),("Rewards","Belohnungen"),("REWARDS","BELOHNUNGEN"),("Scores","Bestenlisten"),("SCORES","BESTENLISTEN"),
 ("Settings","Einstellungen"),("SETTINGS","EINSTELLUNGEN"),("How to play","So wird gespielt"),("HOW TO PLAY","SO WIRD GESPIELT"),
 ("About","Über das Spiel"),("Privacy","Datenschutz"),("Support","Support"),("Shop","Shop"),("INFO","INFO"),("MENU","MENÜ"),
 ("PULSE POP","PULSE POP"),("LEVEL %d","LEVEL %d"),("Level %d","Level %d"),("BEST %d","REKORD %d"),("PULSES %d","PULSE %d"),
 ("BEST CHAIN x%d","BESTE KETTE x%d"),("CHAIN x%d","KETTE x%d"),("UNDO (%d)","ZURÜCK (%d)"),("HINT","TIPP"),("RESTART","NEUSTART"),
 ("PAUSED","PAUSE"),("SAVE AND LEAVE","SPEICHERN UND VERLASSEN"),("GAME OVER","SPIEL VORBEI"),("TIME UP","ZEIT ABGELAUFEN"),
 ("NO MOVES LEFT","KEINE ZÜGE MEHR"),("NEW RECORD","NEUER REKORD"),("PLAY AGAIN","NOCHMAL"),("FINISH ROUND","RUNDE BEENDEN"),("Move preview","Zugvorschau"),("Zen best","Zen-Rekord"),("Survival best","Überleben-Rekord"),("Bosses defeated","Bosse besiegt"),("ROUND COMPLETE","RUNDE BEENDET"),("PRACTICE RUN, FIRST TRY COUNTS","ÜBUNGSRUNDE, DER ERSTE VERSUCH ZÄHLT"),("TRY AGAIN","NOCHMAL VERSUCHEN"),
 ("NEXT","WEITER"),("NEXT CHALLENGE","NÄCHSTE AUFGABE"),("NOT QUITE","FAST"),("PERFECT CLEAR!","BRETT GELEERT!"),("MULTIPLIER +1","MULTIPLIKATOR +1"),
 ("SHARE RESULT","ERGEBNIS TEILEN"),("Result copied to clipboard","Ergebnis in die Zwischenablage kopiert"),("Undone","Zurückgenommen"),
 ("+%d XP   LEVEL %d","+%d EP   LEVEL %d"),("Pulses %d   Popped %d   Best chain x%d","Pulse %d   Gepoppt %d   Beste Kette x%d"),
 ("Achievement: %s","Erfolg: %s"),("Pulse Pop Daily #%d: %d points, best chain x%d","Pulse Pop Tagespuls #%d: %d Punkte, beste Kette x%d"),
 ("TAP THE GLOWING CELL","TIPPE AUF DAS LEUCHTENDE FELD"),("Tap the glowing cell.","Tippe auf das leuchtende Feld."),
 ("Tap a cell. Stones within reach slide towards it.","Tippe auf ein Feld. Steine in Reichweite gleiten darauf zu."),
 ("SKIP","ÜBERSPRINGEN"),("START PLAYING","LOS GEHT'S"),("REPLAY TUTORIAL","TUTORIAL WIEDERHOLEN"),("Well done.","Gut gemacht."),
 ("ON","AN"),("OFF","AUS"),("Language","Sprache"),("Automatic","Automatisch"),("English","English"),("Deutsch","Deutsch"),
 ("Music","Musik"),("Sound effects","Soundeffekte"),("Mute all sound","Ton ganz aus"),("Vibration","Vibration"),
 ("Reduced effects (saves battery)","Weniger Effekte (spart Akku)"),("Reset all progress","Gesamten Fortschritt löschen"),
 ("Really delete everything? Tap again","Wirklich alles löschen? Nochmal tippen"),("Really","Wirklich"),
 ("Colour-blind mode","Farbenblind-Modus"),("High contrast","Hoher Kontrast"),("Reduce motion","Weniger Bewegung"),("Large text","Große Schrift"),
 ("Same board for everyone today","Heute für alle dasselbe Brett"),("Score as much as you can in 60 seconds","Hol in 60 Sekunden so viele Punkte wie möglich"),
 ("Your personal bests on this device","Deine Bestwerte auf diesem Gerät"),("Today","Heute"),("%d days ago","vor %d Tagen"),
 ("Daily Pulse, last 7 days","Tagespuls, letzte 7 Tage"),("Classic best","Klassisch, Rekord"),("Time Attack best","Zeitrennen, Rekord"),("Endless best","Endlos, Rekord"),
 ("%d / %d completed","%d / %d geschafft"),("%d / %d XP","%d / %d EP"),("%d / %d unlocked","%d / %d freigeschaltet"),("%d s","%d s"),("%d min","%d Min."),
 ("Rounds played","Gespielte Runden"),("Highest score","Höchste Punktzahl"),("Average score","Durchschnittliche Punktzahl"),("Best chain","Beste Kette"),
 ("Pulses fired","Abgefeuerte Pulse"),("Stones popped","Gepoppte Steine"),("Longest run","Längste Runde"),("Total play time","Gesamte Spielzeit"),
 ("Challenges won","Aufgaben geschafft"),("Daily streak","Tagesserie"),("Best daily streak","Beste Tagesserie"),("Perfect clears","Leere Bretter"),
 ("Coins: %d","Münzen: %d"),("Daily reward: %d coins","Tagesbelohnung: %d Münzen"),("Daily reward claimed. Streak %d","Tagesbelohnung abgeholt. Serie %d"),
 ("Streak freezes: %d (one is earned every 7 days, it covers one missed day)","Serienschutz: %d (alle 7 Tage gibt es einen, er deckt einen verpassten Tag ab)"),
 ("Season: %s (%d days left)","Saison: %s (noch %d Tage)"),("Tier %d of %d. Rewards are cosmetic and coins only.","Stufe %d von %d. Die Belohnungen sind nur Aussehen und Münzen."),
 ("Claim 1 season reward","1 Saisonbelohnung abholen"),("Claim %d season rewards","%d Saisonbelohnungen abholen"),("No season rewards waiting","Keine Saisonbelohnungen offen"),
 ("Daily quests","Tagesaufträge"),("Weekly quests","Wochenaufträge"),("%s   %d / %d   (+%d coins)","%s   %d / %d   (+%d Münzen)"),("%s   claimed","%s   abgeholt"),
 ("Cosmetics never change rules or score. Coins: %d","Aussehen ändert nie Regeln oder Punkte. Münzen: %d"),("  (equipped)","  (aktiv)"),
 ("  (%d coins)","  (%d Münzen)"),("  (level %d)","  (Level %d)"),("  (season reward)","  (Saisonbelohnung)"),("Tap again to buy for %d coins","Nochmal tippen: für %d Münzen kaufen"),
 ("Special stones","Spezialsteine"),("Global leaderboards are not part of this version.","Globale Bestenlisten gehören nicht zu dieser Version."),
 ("Pulse Pop is free to play. This version contains no purchases and no ads.","Pulse Pop ist kostenlos. Diese Version enthält keine Käufe und keine Werbung."),
 # tutorial
 ("Send a pulse","Pulse senden"),("Chain reactions","Kettenreaktionen"),("Bomb stones","Bombensteine"),("More special stones","Weitere Spezialsteine"),("Your tools","Deine Werkzeuge"),
 ("Tap the glowing empty cell. Stones in line with it slide towards it. Three connected stones of one colour pop.","Tippe auf das leuchtende leere Feld. Steine in einer Linie mit ihm gleiten darauf zu. Drei verbundene Steine einer Farbe poppen."),
 ("Every popped cell pulls its neighbours in. If that makes a new group, it pops too. Chains multiply points and give pulses back.","Jedes gepoppte Feld zieht seine Nachbarn nach. Entsteht dadurch eine neue Gruppe, poppt auch sie. Ketten vervielfachen die Punkte und geben Pulse zurück."),
 ("A stone with a bomb clears the 3 by 3 area around it when it pops. Tap the glowing cell.","Ein Stein mit Bombe räumt beim Poppen das 3 x 3 große Feld um sich herum ab. Tippe auf das leuchtende Feld."),
 ("Arrow stones clear a whole row or column. The cross doubles into a multiplier. The ring changes colour after every pulse. The magnet never moves and pulls a stone of its colour next to it. Special stones appear after your first pulses.",
  "Pfeilsteine räumen eine ganze Zeile oder Spalte ab. Das Kreuz erhöht den Multiplikator. Der Ring wechselt nach jedem Pulse die Farbe. Der Magnet bewegt sich nie und zieht einen Stein seiner Farbe neben sich. Spezialsteine tauchen nach den ersten Pulsen auf."),
 ("You have a limited number of pulses. Chains give some back. Undo takes back your last pulse. Hint shows a good move. Pulses that move nothing cost nothing. Open How to play any time from the menu.",
  "Du hast nur begrenzt viele Pulse. Ketten geben einige zurück. Mit Zurück nimmst du den letzten Pulse zurück. Der Tipp zeigt einen guten Zug. Pulse, die nichts bewegen, kosten nichts. Die Anleitung findest du jederzeit im Menü."),
 # help
 ("Tap a cell. A pulse runs from it in four directions, 4 cells far. Every stone it reaches slides towards the cell until it meets another stone.","Tippe auf ein Feld. Von dort läuft ein Pulse in vier Richtungen, 4 Felder weit. Jeder Stein, den er erreicht, gleitet auf das Feld zu, bis er auf einen anderen Stein trifft."),
 ("Three or more connected stones of the same colour pop. Score is 10 x n x (n - 2) x chain level for n stones.","Drei oder mehr verbundene Steine derselben Farbe poppen. Die Punkte sind 10 x n x (n - 2) x Kettenstufe bei n Steinen."),
 ("Each popped cell pulls its direct neighbours in. New groups pop as the next chain level. A chain of 2 or 3 gives 1 pulse back, a chain of 4 or more gives 2.","Jedes gepoppte Feld zieht seine direkten Nachbarn nach. Neue Gruppen poppen als nächste Kettenstufe. Eine Kette von 2 oder 3 gibt 1 Pulse zurück, eine Kette ab 4 gibt 2."),
 ("Clear the whole board for 500 bonus points. A pulse that moves nothing costs nothing. After each pulse new stones appear. The game ends when you have no pulses left or no pulse can move a stone.","Räume das ganze Brett für 500 Bonuspunkte. Ein Pulse, der nichts bewegt, kostet nichts. Nach jedem Pulse erscheinen neue Steine. Das Spiel endet, wenn du keine Pulse mehr hast oder kein Pulse mehr einen Stein bewegen kann."),
 ("Bomb","Bombe"),("Pops the 3 x 3 area around it when it is part of a popped group.","Poppt das 3 x 3 große Feld um sich, wenn er Teil einer gepoppten Gruppe ist."),
 ("Arrow left and right","Pfeil links und rechts"),("Clears its whole row when popped.","Räumt beim Poppen seine ganze Zeile ab."),
 ("Arrow up and down","Pfeil hoch und runter"),("Clears its whole column when popped.","Räumt beim Poppen seine ganze Spalte ab."),
 ("Cross","Kreuz"),("Adds 1 to the chain multiplier of that pop.","Erhöht den Kettenmultiplikator dieses Poppens um 1."),
 ("Ring","Ring"),("Changes colour after every pulse.","Wechselt nach jedem Pulse die Farbe."),
 ("Magnet","Magnet"),("Never slides. Pulls a stone of its colour from 2 cells away next to it.","Gleitet nie. Zieht einen Stein seiner Farbe aus 2 Feldern Entfernung neben sich."),
 ("Prism","Prisma"),("Takes the colour of the group it touches, so it always joins the next pop.","Nimmt die Farbe der Gruppe an, die er berührt, und poppt deshalb immer mit."),
 ("Nova","Nova"),("Pops a diamond with radius 2 around it when it is part of a popped group.","Poppt eine Raute mit Radius 2 um sich, wenn er Teil einer gepoppten Gruppe ist."),
 ("Time","Zeit"),("Gives 1 pulse back and, in Time Attack, 3 seconds.","Gibt 1 Pulse zurück und im Zeitrennen 3 Sekunden."),
 ("Freeze","Frost"),("Skips the next spawn of new stones. Up to 2 freezes can be stored.","Überspringt das nächste Nachrücken neuer Steine. Bis zu 2 Frostladungen werden gespeichert."),
 ("Gravity","Schwerkraft"),("Pulls every stone within 2 cells towards the empty cells it leaves behind.","Zieht jeden Stein im Umkreis von 2 Feldern in die leeren Felder, die er hinterlässt."),
 # about / privacy / support (paragraphs)
 ("14 pulses. Chains refund pulses.","14 Pulse. Ketten geben Pulse zurück."),("60 seconds. Chains add time.","60 Sekunden. Ketten geben Zeit."),
 ("Bosses","Bosse"),("BOSSES","BOSSE"),("ZEN","ZEN"),("SURVIVAL","ÜBERLEBEN"),("%d / %d defeated","%d / %d besiegt"),("FIGHT","KÄMPFEN"),("AGAIN","NOCHMAL"),
 ("BOSS DEFEATED","BOSS BESIEGT"),("NEXT BOSS","NÄCHSTER BOSS"),("That pulse moves nothing. It costs no pulse.","Dieser Pulse bewegt nichts. Er kostet keinen Pulse."),
 ("one tap. one pulse. a chain reaction.","ein tipp. ein pulse. eine kettenreaktion."),("DAILY PULSE","TAGESPULS"),
 ("REPLAY","WIEDERHOLUNG"),("Replay finished","Wiederholung beendet"),("WATCH BEST RUN","BESTE RUNDE ANSEHEN"),
 ("TIME STONE","ZEITSTEIN"),("FREEZE","FROST"),("+%d PULSE","+%d PULSE"),
 ("Pulse Pop","Pulse Pop"),("One tap. One pulse. A chain reaction.","Ein Tipp. Ein Pulse. Eine Kettenreaktion."),
 ("Tap a cell to send out a pulse. Every stone within reach slides towards the cell until it hits another stone. Three or more connected stones of the same colour pop. Popped cells pull their neighbours in, which can start the next chain. Chains multiply your points and refund pulses.",
  "Tippe auf ein Feld, um einen Pulse auszusenden. Jeder Stein in Reichweite gleitet auf das Feld zu, bis er auf einen anderen Stein trifft. Drei oder mehr verbundene Steine derselben Farbe poppen. Gepoppte Felder ziehen ihre Nachbarn nach, was die nächste Kette auslösen kann. Ketten vervielfachen deine Punkte und geben Pulse zurück."),
 ("Built with Godot 4. All sounds are synthesised in the game, all graphics are drawn in code.","Gebaut mit Godot 4. Alle Klänge werden im Spiel erzeugt, alle Grafiken im Code gezeichnet."),
 ("Pulse Pop works completely offline.","Pulse Pop funktioniert komplett offline."),
 ("This version does not collect, transmit or share any personal data. It has no accounts, no analytics, no ads and no network access.","Diese Version erfasst, überträgt oder teilt keine personenbezogenen Daten. Sie hat keine Konten, keine Analyse, keine Werbung und keinen Netzwerkzugriff."),
 ("Your progress (scores, statistics, settings) is stored in one file on this device. You can delete it any time with 'Reset all progress' in Settings, or by uninstalling the game.","Dein Fortschritt (Punkte, Statistiken, Einstellungen) liegt in einer Datei auf diesem Gerät. Du kannst sie jederzeit mit 'Gesamten Fortschritt löschen' in den Einstellungen oder durch Deinstallieren des Spiels entfernen."),
 ("If online features (global leaderboards, cloud saves) are added later, they will be optional, will be described here before release, and the game will stay fully playable without them.","Falls später Online-Funktionen (globale Bestenlisten, Cloud-Speicherstand) hinzukommen, sind sie optional, werden vor der Veröffentlichung hier beschrieben, und das Spiel bleibt ohne sie vollständig spielbar."),
 ("Having a problem or an idea?","Ein Problem oder eine Idee?"),
 ("The support contact for the store release is added by the publisher before the game goes live. Until then, please report problems through the project's issue tracker on GitHub.","Den Support-Kontakt für die Store-Version trägt der Herausgeber ein, bevor das Spiel erscheint. Bis dahin melde Probleme bitte über den Issue-Tracker des Projekts auf GitHub."),
 ("When reporting, mention your device, OS version and what you did right before the problem happened.","Nenne dabei dein Gerät, die Betriebssystemversion und was du direkt vor dem Problem getan hast."),
 # modes info
 ("No pressure. Plenty of undo. Plays until no move is left.","Ohne Druck. Viele Züge zurück. Läuft, bis kein Zug mehr möglich ist."),
 ("No undo, no refunds, high score target.","Kein Zurück, keine Rückgabe, nur die Bestmarke zählt."),
 ("Few pulses, fast ramp. How long do you last?","Wenige Pulse, schneller Anstieg. Wie lange hältst du durch?"),
 ("More colours and stones the longer you last.","Je länger du durchhältst, desto mehr Farben und Steine."),
 ("One board for everyone, one try per day counts.","Ein Brett für alle, pro Tag zählt ein Versuch."),
 ("Five special boards with their own rules.","Fünf besondere Bretter mit eigenen Regeln."),
 ("Many special stones, few pulses.","Viele Spezialsteine, wenige Pulse."),
 ("Only 3 colours, but each pulse is precious.","Nur 3 Farben, aber jeder Pulse zählt."),
 ("Pulses only reach 2 cells.","Pulse reichen nur 2 Felder weit."),
 ("Stones spawn fast: 5 per pulse.","Steine rücken schnell nach: 5 pro Pulse."),
 ("The Narrow Wave","Die schmale Welle"),("Stone Garden","Steingarten"),("Mirror Court","Spiegelhof"),("Storm Front","Sturmfront"),("The Last Pulse","Der letzte Pulse"),
 ("Reach %d points, %d pulses to start","Erreiche %d Punkte, Start mit %d Pulsen"),("Trigger a chain of %d, %d pulses to start","Löse eine Kette von %d aus, Start mit %d Pulsen"),
 ("Pop %d stones (shape: %s), %d pulses to start","Poppe %d Steine (Form: %s), Start mit %d Pulsen"),("Pop %d stones, %d pulses to start","Poppe %d Steine, Start mit %d Pulsen"),
 ("circle","Kreis"),("diamond","Raute"),("square","Quadrat"),("triangle","Dreieck"),("hexagon","Sechseck"),("star","Stern"),
 ("+%d more achievements","+%d weitere Erfolge"),("This save is from a newer version. Update the game, until then nothing is stored.","Dieser Spielstand stammt aus einer neueren Version. Aktualisiere das Spiel, bis dahin wird nichts gespeichert."),
 ("Clear the whole board","Räume das ganze Brett"),("Clear the whole board.","Räume das ganze Brett."),
 # colours
 ("Cyan","Türkis"),("Pink","Pink"),("Orange","Orange"),("Purple","Lila"),("Yellow","Gelb"),("Green","Grün"),
 # cosmetics
 ("Neon","Neon"),("Sunset","Sonnenuntergang"),("Ocean","Ozean"),("Aurora","Aurora"),("High Contrast","Hoher Kontrast"),("Candy","Bonbon"),("Royal Gold","Königsgold"),("Ember","Glut"),
 ("Classic Glow","Klassisches Leuchten"),("Flat","Flach"),("Crystal","Kristall"),("Drifting Orbs","Treibende Kugeln"),("Neon Grid","Neon-Raster"),("Starfield","Sternenfeld"),("Plain","Schlicht"),
 ("Classic Ring","Klassischer Ring"),("Double Ring","Doppelring"),("Spark Burst","Funkenstoß"),("Round","Rund"),("Pixels","Pixel"),("Stardust","Sternenstaub"),
 ("No frame","Kein Rahmen"),("Cyan Ring","Türkiser Ring"),("Gold Ring","Goldring"),("Pink Pulse","Pinker Puls"),("Classic Pop","Klassisches Poppen"),("Shockwave","Schockwelle"),("Rainbow Text","Regenbogenschrift"),
 ("Dawn Ring","Morgenring"),("Dawn Dust","Morgenstaub"),("Dawn Burst","Morgenstoß"),("Tide Ring","Gezeitenring"),("Tide Dust","Gezeitenstaub"),("Tide Burst","Gezeitenstoß"),
 ("Ember Ring","Glutring"),("Ember Dust","Glutstaub"),("Ember Burst","Glutstoß"),("Frost Ring","Frostring"),("Frost Dust","Froststaub"),("Frost Burst","Froststoß"),
 ("Neon Dawn","Neon-Morgen"),("Deep Tide","Tiefe Flut"),("Ember Night","Glutnacht"),("Frost Pulse","Frostpuls"),
 ("Colour themes","Farbthemen"),("Stone skins","Steinoberflächen"),("Backgrounds","Hintergründe"),("Pulse effects","Pulse-Effekte"),("Particles","Partikel"),("Profile frames","Profilrahmen"),("Combo effects","Kombo-Effekte"),
 ("Season pass (cosmetic track)","Saisonpass (kosmetische Leiste)"),("Remove ads","Werbung entfernen"),
]:
    add(en, de)

# ---- achievements ----
ACH = [
 ("First Pulse","Erster Pulse","Fire your first pulse.","Feuere deinen ersten Pulse ab."),
 ("First Pop","Erstes Poppen","Pop your first group.","Poppe deine erste Gruppe."),
 ("First Combo","Erste Kombo","Trigger a chain of 2.","Löse eine Kette von 2 aus."),
 ("Chain Reaction","Kettenreaktion","Trigger a chain of 3.","Löse eine Kette von 3 aus."),
 ("Domino","Domino","Trigger a chain of 4.","Löse eine Kette von 4 aus."),
 ("Combo Master","Kombo-Meister","Trigger a chain of 5.","Löse eine Kette von 5 aus."),
 ("Overload","Überlastung","Trigger a chain of 7.","Löse eine Kette von 7 aus."),
 ("1,000 Points","1.000 Punkte","Score 1,000 points in one run.","Erreiche 1.000 Punkte in einer Runde."),
 ("5,000 Points","5.000 Punkte","Score 5,000 points in one run.","Erreiche 5.000 Punkte in einer Runde."),
 ("10,000 Points","10.000 Punkte","Score 10,000 points in one run.","Erreiche 10.000 Punkte in einer Runde."),
 ("25,000 Points","25.000 Punkte","Score 25,000 points in one run.","Erreiche 25.000 Punkte in einer Runde."),
 ("50,000 Points","50.000 Punkte","Score 50,000 points in one run.","Erreiche 50.000 Punkte in einer Runde."),
 ("Regular","Stammspieler","Play 10 rounds.","Spiele 10 Runden."),
 ("Dedicated","Engagiert","Play 50 rounds.","Spiele 50 Runden."),
 ("Devoted","Hingebungsvoll","Play 200 rounds.","Spiele 200 Runden."),
 ("Hundred Pulses","Hundert Pulse","Fire 100 pulses.","Feuere 100 Pulse ab."),
 ("Thousand Pulses","Tausend Pulse","Fire 1,000 pulses.","Feuere 1.000 Pulse ab."),
 ("Popper","Popper","Pop 100 stones.","Poppe 100 Steine."),
 ("Demolition","Abriss","Pop 1,000 stones.","Poppe 1.000 Steine."),
 ("Daily Streak","Tagesserie","Play Daily Pulse 3 days in a row.","Spiele den Tagespuls an 3 Tagen hintereinander."),
 ("Week of Pulses","Woche der Pulse","Play Daily Pulse 7 days in a row.","Spiele den Tagespuls an 7 Tagen hintereinander."),
 ("Month of Pulses","Monat der Pulse","Play Daily Pulse 30 days in a row.","Spiele den Tagespuls an 30 Tagen hintereinander."),
 ("Daily Player","Tagesspieler","Play Daily Pulse once.","Spiele den Tagespuls einmal."),
 ("Challenger","Herausforderer","Win a challenge.","Schaffe eine Aufgabe."),
 ("Challenge Seeker","Aufgabensucher","Win 10 challenges.","Schaffe 10 Aufgaben."),
 ("Challenge Hunter","Aufgabenjäger","Win 25 challenges.","Schaffe 25 Aufgaben."),
 ("Perfect Challenge","Perfekte Aufgaben","Win all 50 challenges.","Schaffe alle 50 Aufgaben."),
 ("Clean Slate","Leeres Brett","Clear the whole board.","Räume das ganze Brett."),
 ("Endless Survivor","Endlos-Überlebender","Fire 50 pulses in one Endless run.","Feuere 50 Pulse in einer Endlos-Runde ab."),
 ("Speed Demon","Tempoteufel","Score 2,000 points in Time Attack.","Erreiche 2.000 Punkte im Zeitrennen."),
 ("Rising Star","Aufsteiger","Reach player level 5.","Erreiche Spielerlevel 5."),
 ("Veteran","Veteran","Reach player level 10.","Erreiche Spielerlevel 10."),
]
for a in ACH: add(a[0], a[1]); add(a[2], a[3])
# quests
for en, de in [
 ("Play 2 rounds","Spiele 2 Runden"),("Score 500 in one round","Erreiche 500 Punkte in einer Runde"),("Pop 30 stones","Poppe 30 Steine"),("Trigger a chain of 2","Löse eine Kette von 2 aus"),
 ("Trigger a chain of 3","Löse eine Kette von 3 aus"),("Score 1,000 in one round","Erreiche 1.000 Punkte in einer Runde"),("Pop 80 stones","Poppe 80 Steine"),("Fire 3 special stones","Feuere 3 Spezialsteine ab"),
 ("Trigger a chain of 4","Löse eine Kette von 4 aus"),("Score 2,000 in one round","Erreiche 2.000 Punkte in einer Runde"),("Play Daily Pulse","Spiele den Tagespuls"),
 ("Play 15 rounds","Spiele 15 Runden"),("Pop 300 stones","Poppe 300 Steine"),("Trigger a chain of 5","Löse eine Kette von 5 aus"),("Score 3,000 in one round","Erreiche 3.000 Punkte in einer Runde"),
 ("Win 3 challenges","Schaffe 3 Aufgaben"),("Play Daily Pulse on 5 days","Spiele den Tagespuls an 5 Tagen"),("Fire 20 special stones","Feuere 20 Spezialsteine ab"),("Fire 150 pulses","Feuere 150 Pulse ab"),
 ("Trigger a chain of 2.","Löse eine Kette von 2 aus."),
]: add(en, de)
# remaining achievement-style texts present in cosmetics/other
for en, de in [("Save","Speichern"),("GET","HOLEN"),("POST","POST")]:
    pass

def esc(s): return s.replace("\\","\\\\").replace('"','\\"').replace("\n","\\n")
out = ['# German translation of Pulse Pop. The English source text is the message id.',
       'msgid ""','msgstr ""','"Content-Type: text/plain; charset=UTF-8\\n"','"Language: de\\n"','"Plural-Forms: nplurals=2; plural=(n != 1);\\n"','']
for en in sorted(D):
    out += ['msgid "%s"' % esc(en), 'msgstr "%s"' % esc(D[en]), '']
pathlib.Path(__file__).resolve().parent.parent.joinpath("locales/de.po").write_text("\n".join(out), encoding="utf-8")
print(len(D), "entries")
