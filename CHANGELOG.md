# Siegel-Helfer / Paladin Seals – Changelog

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
