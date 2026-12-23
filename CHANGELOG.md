# Siegel-Helfer / Paladin Seals – Changelog

## 1.4.3 (24.12.2026)
- **Behoben: Fehlermeldung nach dem Einloggen.** Das Spiel sperrt an einer Stelle die Rückmeldung, wann der Wechsel- oder Zurück-Hinweis erscheint („Cannot assign script handler for 'onshow'“). Das Addon fängt die Sperre jetzt ab, Ton und Leuchten richten sich dann nach der eigenen Stapel-Zählung.

## 1.4.2 (21.12.2026)
- **Umbau: Zeiten, Echo und Hinweise zeigt jetzt das Spiel selbst an.** Im Kampf hält WoW Forever die Buff-Werte geheim, darum hat das Addon bisher mitgezählt und geschätzt. Das ging immer wieder daneben. Jetzt zeichnet das Spiel die Zahlen direkt vom Buff, so wie in der Buff-Leiste, auch im Kampf:
  - Siegel-Restzeit in der Bogen-Mitte, oben am Bogen und auf der Siegel-Leiste
  - Echo-Symbol mit Echo-Restzeit neben dem Siegel
  - „Wechseln: …“ bei 3 Stapeln und „Zurück: …“, sobald auch das Wechsel-Siegel 3 Stapel hat (beide Hinweise richten sich nach „Wechseln ab … Stapeln“)
  - Ton und blaues Leuchten folgen diesem Hinweis.
  Bietet ein Spielstand diese Anzeige nicht an, nimmt das Addon automatisch wieder die eigene Zählung. Idee wie in „Pally Seal Cooldowns“ (MIT) und iSealTwist, eigener Code.
- **Neu: Wechsel-Hinweis als Text abschaltbar.** Im Menü „Wechsel-Hinweis als Text“ oder mit `/siegel hinweis an|aus`. Ton und Leuchten bleiben auch ohne Text.
- **Siegel-Restzeit im Kampf stimmt wieder.** Mit Siegel des Befehls meldet das Spiel jeden Befehl-Treffer als Zauber mit dem gleichen Namen. Das Addon hielt das für ein neues Wirken und setzte die Restzeit jedes Mal auf 30 zurück, so lag die Anzeige bis zu 12 Sekunden daneben. Jetzt zählt nur das echte Wirken eines Siegels (geprüft an einem Kampf-Protokoll aus dem Spiel).
- **Wechsel- und Zurück-Hinweis nur noch im Kampf.** Nach dem Kampf blinkte „Zurück“ noch bis zu 15 Sekunden weiter.
- **Restzeiten wie in der Buff-Leiste.** Siegel und Echo zeigen die Sekunden jetzt abgerundet wie das Spiel, bisher stand im Addon immer 1 Sekunde mehr. Die Echo-Zeit läuft ab dem Schlag, nicht ab der späteren Treffer-Meldung.
- **Hinweis steht nicht mehr doppelt da.** Ist der Siegel-Bogen an, zeigt nur er den Text, die Leiste leuchtet nur noch das passende Siegel an.
- **Wechsel-Hinweis kam nicht mehr.** Der heilige Schaden der Siegel trifft bei jedem Schlag das Ziel. Das Addon hielt diese Meldungen für Nahkampf-Meldungen und wartete dann vergeblich auf einen gemeldeten Treffer. Jetzt zählen nur echte Nahkampf-Meldungen, sonst wertet das Addon wieder die Echo-Buffs aus.
- **Treffer werden jetzt dem richtigen Schlag zugeordnet.** Die Treffer-Meldung vom Server kommt bis zu 1,7 Sekunden nach dem Schlag an. Bisher wartete das Addon nur 0,35 Sekunden und hat darum keinen Treffer erkannt.
- `/siegel echo` zeigt zusätzlich, wie viele Meldungen vom Ziel Nahkampf waren, und die durchschnittliche Verzögerung.
- Neu: `/siegel log an` schreibt ein Protokoll für die Fehlersuche in die gespeicherten Einstellungen.

## 1.4.1 (20.12.2026)
- **Wichtiger Fehler behoben: Schläge, Treffer und Waffenwechsel kamen nie beim Addon an.** Beim Start wollte das Addon ein Ereignis anmelden, das WoW Forever nicht mehr kennt. Dabei brach die Anmeldung ab, und alles danach fehlte: Schwungtimer, Stapel-Zählung im Kampf, Treffer-Erkennung, Waffentempo. Jetzt wird jedes Ereignis einzeln angemeldet.
- **Stapel im Kampf genauer gezählt.** Seit die Schläge ankommen, zählte jede beliebige Buff-Änderung beim Schlag als Stapel. Darum kam der Wechsel-Hinweis zu früh. Jetzt zählt ein Stapel nur, wenn das Ziel einen Treffer meldet. Meldet das Ziel nichts Lesbares, zählt nur ein neuer Buff oder das bekannte Echo. `/siegel echo` zeigt, wie die Schläge gewertet wurden.
- **Schwungtimer im Bogen** hat eine eigene Option „Schwungtimer im Bogen“ im Menü, standardmäßig an. Er hängt nicht mehr am alten Schwungbalken.
- Der Schwungtimer ist breiter und heller, damit er neben dem Siegel-Bogen gut zu sehen ist.
- Hält das Spiel die Schlagdauer im Kampf geheim, nimmt das Addon die zuletzt bekannte Dauer.
- `/siegel status` zeigt jetzt Version, Startfehler, gemeldete Schläge und woher die Schlagdauer kommt.
- Fehler beim Zeichnen oder Start erscheinen jetzt rot im Chat, statt die Anzeige stumm anzuhalten.

## 1.4.0 (18.12.2026)
Verbesserungen nach dem Vergleich mit „PaladinSealHUD“. Übernommen wurden Ideen, kein Code.
- **Neu: Siegel-Bogen neben deiner Figur.** Ein weicher, leuchtender Bogen in der Farbe des Siegels zeigt die Restzeit und leert sich von oben, mit Funken an der Spitze.
  - Innen läuft der **Schwungtimer** als dünner zweiter Bogen mit.
  - In der Mitte steht das aktive Siegel mit großer Restzeit, daneben das Echo-Symbol mit Stapel-Quadraten.
  - Oben am Bogen sitzt das Wechsel-Siegel. Bei einem Wechsel-Hinweis leuchtet das passende Symbol blau.
  - **Beide Symbole sind klickbar:** Die Mitte wirkt dein Haupt-Siegel, oben wirkt das Wechsel-Siegel. Haupt-Siegel ist Slot 1, mit „Siegel-Paar nach Waffentempo“ das Siegel aus dem Plan.
  - Wahlweise **links oder rechts** (gespiegelt), Größe 50–200 %. Zum Verschieben das Fenster entsperren und den Rahmen ziehen.
  - Einstellungen im Menü: „Bogen anzeigen“, „Bogen rechts (gespiegelt)“, „Bogen-Größe“, „Siegel-Leiste anzeigen“. Befehle: `/siegel seite links | rechts`, `/siegel leiste`.
  - Funke, Leuchten und goldener Symbolrahmen wurden mit Higgsfield erstellt.
- **Siegel-Leiste abschaltbar**, wenn dir der Bogen reicht.
- **Genaue Siegelzeit auch im Kampf.** Das Addon merkt sich die Buff-Nummer deines Siegels und fragt das Spiel nach dessen Laufzeit. Sind die Zahlen lesbar, stimmt die Restzeit genau. Hält das Spiel sie geheim, zeichnet es die Uhr am Slot selbst. Verschwindet das Siegel im Kampf, merkt das Addon es jetzt sofort.
- **Treffer sicherer erkannt.** Das Ziel meldet jeden Treffer, Fehlschlag, jedes Ausweichen und Parieren. Ein parierter oder verfehlter Schlag zählt keinen Stapel mehr, auch wenn sich gerade zufällig ein Buff ändert. `/siegel echo` zeigt, wie der letzte Schlag gewertet wurde.
- **Neu: Siegel-Paar nach Waffentempo** (Häkchen im Menü oder `/siegel tempo`). Bis 2,5 Sek.: Rechtschaffenheit 3 Stapel, dann Furor. 2,6 bis 3,2: Rechtschaffenheit 2 Stapel, dann Befehl. Ab 3,3: Befehl 3 Stapel, dann Rechtschaffenheit. Das Tempo liest das Addon aus dem Tooltip deiner Waffe.
- **Neu: Ton „Glocke“ mit eigener Lautstärke** in 10-%-Schritten (Menü oder `/siegel lautstaerke 10-100`), unabhängig von der Spiel-Lautstärke.
- `/siegel status` zeigt jetzt, woher die Restzeit kommt, und das Waffentempo.

## 1.3.0 (17.12.2026)
Wünsche und Fehlerberichte aus den 37 CurseForge-Kommentaren zu „Pally Seal Cooldowns“ geprüft und übernommen, wo sie passen:
- **Neu: Tonauswahl.** Raid-Warnung, Bereitschaft, Wecker, Flüstern oder eine **eigene Datei** (für alle, denen die Töne zu leise sind). Für die eigene Datei legst du `Warnton.ogg` (oder `.mp3` / `.wav`) in den Ordner `SiegelHelfer` und startest das Spiel neu, weil `/reload` neue Dateien nicht findet. Wählen kannst du im Menü (-/+ spielt den Ton zur Probe) oder mit `/siegel ton`.
- **Neu: Ton beim Wechseln eigens schaltbar.** „Warnton“ gilt jetzt nur noch für Ablauf und fehlendes Siegel, „Ton beim Wechseln“ für den Stapel-Hinweis. In den Kommentaren war der Stapel-Ton bei dem anderen Addon zu aufdringlich.
- **Neu: Eintrag unter Esc > Optionen > AddOns > Siegel-Helfer** mit Knopf, der das Einstellungsmenü öffnet.
- **Neu: Minimap-Knopf** mit dem Siegel-Helfer-Logo. Linksklick öffnet das Menü, Rechtsklick sperrt bzw. entsperrt das Fenster, durch Ziehen verschiebst du ihn am Rand. `/siegel minimap` blendet ihn aus, `/siegel minimap reset` setzt ihn zurück. Läuft „Addon Schmiede: Paladin“, gibt es nur dessen Knopf.
- **Schwungbalken in der Farbe des aktiven Siegels** (Befehl orange, Rechtschaffenheit gelb, Furor rot …), blau, solange ein Wechsel-Hinweis steht.
- **Behoben:** Stellt man das Addon auf eine andere Sprache als das Spiel, zeigen Tooltips, Wechsel-Hinweis und Chat-Meldungen die Siegelnamen jetzt in der Addon-Sprache. Vorher stand zum Beispiel im englischen Modus „Siegel des Furors“.
- Schon vorhanden und in den Kommentaren gewünscht: Die Warnung „Kein Siegel“ kommt nur im Kampf, das Fenster lässt sich am Balken oben frei verschieben, und im Kampf rechnet das Addon die Siegelzeit ab dem Wirken weiter, statt fälschlich „kein Siegel“ zu melden.

## 1.2.0 (17.12.2026)
Verbesserungen nach dem Vergleich mit dem Addon „Pally Seal Cooldowns“ (Colby, MIT-Lizenz). Übernommen wurden Ideen und Zauber-IDs, kein Code.
- **Stapel jetzt auch im Kampf.** WoW Forever gibt Addons im Kampf bei der Echo-Abfrage einfach keine Antwort. 1.1.0 hätte die Stapel dann verloren.
  - Die drei Punkte am Slot zeichnet jetzt das Spiel selbst (Aura-Container). Sie stimmen auch im Kampf genau.
  - Für Zahl und Wechsel-Hinweis zählt das Addon im Kampf deine Schläge mit: Ein Schlag, nach dem sich kurz darauf eine Aura ändert, hat getroffen und einen Stapel gespeichert. Ein Fehlschlag zählt nicht. Außerhalb des Kampfes liest das Addon die echten Stapel und berichtigt die Zählung.
  - Im Kampf zeigt der Slot die Punkte vom Spiel. Die Zahl erscheint dort nur, wenn sie wirklich gelesen ist.
- **Echte Zauber-IDs der Echo-Buffs** (Befehl, Rechtschaffenheit, Furor, Gerechtigkeit, Licht, Weisheit). Der Buff-Name kommt jetzt in deiner Spielsprache vom Spiel, nichts mehr geraten.
- **Neu: Schwungbalken** unter den Slots (nur mit Entfesselter Zorn). Er zeigt, wann dein nächster Schlag kommt, damit du rechtzeitig vor dem Schlag wechselst. Er wird blau, solange ein Wechsel-Hinweis steht. Abschaltbar im Menü oder mit `/siegel schwung`.
- **Alle Ränge jedes Siegels** werden erkannt (Rang-IDs von talentsforever.com, CC BY 4.0).
- `/siegel echo` zeigt jetzt je Siegel den Echo-Buff mit ID, die Stapel (gelesen oder gezählt) und ob das Spiel die Punkte zeichnet.
- Die Stapel-Anzeige startet erst, wenn das Talent gelernt ist oder schon einmal ein Echo-Buff gesehen wurde. So zählt sie bei anderen Skillungen nichts Falsches.

## 1.1.0 (17.12.2026)
- **Neu: Stapel von Entfesselter Zorn** (Vergelter-Talent, WoW Forever). Jeder Nahkampftreffer speichert eine Kopie deines aktiven Siegels (Buff „Echo des …“, 15 Sek., bis zu 3 Stapel). Der Siegel-Helfer zeigt die Stapel direkt am passenden Siegel-Slot: Zahl oben rechts (weiß 1, gelb 2, orange 3) und drei Punkte unten im Symbol.
- **Neu: Wechsel-Hinweis.** Hat dein aktives Siegel genug Stapel (Standard 3), leuchtet das Siegel, auf das du wechseln sollst, blau, und unter den Slots steht „Wechseln: Siegel der Rechtschaffenheit“ (bzw. Befehl). Der nächste Schlag mit dem anderen Siegel löst die Stapel aus. Danach erscheint „Zurück: Siegel des Befehls“, bis du zurückgewechselt hast (höchstens 15 Sek.). Mit eingeschaltetem Warnton kommt dazu ein Ton.
- Einstellungen im Menü: Häkchen „Stapel (Entf. Zorn)“ und „Wechseln ab: 1–3 Stapeln“. Befehl: `/siegel stapel an | aus | 1-3`.
- Im Kampf hält WoW Forever Buff-Werte oft geheim. Das Addon fragt dann gezielt nach dem Echo-Buff, lässt das Spiel die echte Stapelzahl anzeigen und zählt für den Hinweis selbst mit. Außerhalb des Kampfes lernt es den genauen Buff-Namen, falls die deutsche Übersetzung anders lautet.
- `/siegel echo` zeigt, was das Addon über die Echo-Buffs weiß (zum Prüfen im Spiel). `/siegel test` zeigt jetzt auch volle Stapel und den Hinweis.
- **Behoben: Siegel des Furors zeigte ein Fragezeichen.** Richtige Zauber-IDs (Rang 1 und Rang 7) und das echte Symbol; fehlt eins, kommt das Symbol aus dem Zauberbuch.

## 1.0.1
- Gemeinsames Gedächtnis mit „Addon Schmiede: Paladin“ (Siegeldauer, Richturteil-Abklingzeit).
- Richturteil-Abklingzeit wird selbst mitgezählt, wenn das Spiel sie im Kampf nicht verrät.

## 1.0.0
- Erste Version: 1–7 klickbare Siegel-Slots, Restlaufzeit am aktiven Siegel, Blinken und Warnton vor Ablauf, Warnung ohne Siegel im Kampf, Richturteil-Knopf, Deutsch/Englisch.
