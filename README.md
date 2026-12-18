<p align="center"><img src="media/banner.png" alt="Paladin Seals – Siegel-Helfer" width="720"></p>

# Paladin Seals (Siegel-Helfer) – Siegel per Klick für Paladine in WoW: Forever

[![Discord](https://img.shields.io/badge/Discord-Forever--Addons-5865F2?logo=discord&logoColor=white)](https://discord.gg/uEaAeNwx8R)
[![CurseForge](https://img.shields.io/badge/CurseForge-Paladin%20Seals-F16436?logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/paladin-seals)

> 💬 **Hilfe, Bugs & Ideen:** Komm auf unseren Discord-Server **[Forever-Addons](https://discord.gg/uEaAeNwx8R)**.

Deine Siegel als klickbare Slots nebeneinander: Ein Klick wirkt das Siegel, das aktive Siegel zeigt seine **Restlaufzeit** und **blinkt kurz vor Ablauf**. Im Kampf warnt das Addon, wenn **kein Siegel** aktiv ist, und ein **Richturteil-Knopf** leuchtet, sobald Richturteil bereit ist. Im Spiel heißt das Addon **Siegel-Helfer** (englischer Client: *Paladin Seals*).

---

## Funktionen

- **Neu in 1.4.0: Siegel-Bogen neben deiner Figur** – weicher, leuchtender Bogen in Siegelfarbe mit Restzeit, innen der **Schwungtimer**; in der Mitte das aktive Siegel mit großer Zahl, daneben das Echo mit Stapeln, oben das Wechsel-Siegel. **Beide Symbole sind klickbar.** Links oder rechts (gespiegelt), Größe einstellbar, Siegel-Leiste abschaltbar
- **Genaue Siegelzeit auch im Kampf**, Treffer über die Kampfmeldungen des Ziels (Parieren/Verfehlen zählt keinen Stapel)
- **Siegel-Paar nach Waffentempo** (Option) und Ton **„Glocke“ mit eigener Lautstärke** (10–100 %)
- **1 bis 7 Siegel-Slots**, waagerecht oder senkrecht – Klick (oder eigene Taste) wirkt das Siegel im höchsten Rang
- **Alle Siegel aus WoW Forever:** Rechtschaffenheit, Kreuzfahrer, **Furor**, Gerechtigkeit, Licht, Weisheit, Befehl
- **Restlaufzeit nur am aktiven Siegel** – erst nach dem Wirken, mit goldenem Rahmen und ablaufender Uhr
- **Blinken vor Ablauf** (Standard: letzte 3 Sekunden, einstellbar), auf Wunsch mit **Warnton**
- **Warnung „KEIN SIEGEL!“** im Kampf
- **Richturteil-Knopf** mit Abklingzeit, leuchtet grün, wenn bereit
- **Stapel von Entfesselter Zorn (Vergelter):** drei Punkte und eine Zahl am Siegel-Slot zeigen die Echo-Stapel (bis 3), **auch im Kampf**
- **Wechsel-Hinweis:** Bei vollen Stapeln leuchtet das nächste Siegel blau, „Wechseln: …“ und auf Wunsch ein Ton; danach „Zurück: …“
- **Schwungbalken** in der Farbe des aktiven Siegels: zeigt, wann dein nächster Schlag kommt
- **Tonauswahl:** Raid-Warnung, Bereitschaft, Wecker, Flüstern oder eigene Datei `Warnton.ogg` (bzw. `.mp3` / `.wav`) im Ordner `SiegelHelfer`
- **Minimap-Knopf** und Eintrag unter **Esc > Optionen > AddOns**
- **Funktioniert im Kampf:** Hält das Spiel Buffs geheim, zählt das Addon dein Wirken mit. Die echte Siegeldauer lernt es aus dem Buff
- **Einstellungsmenü** (`/siegel`): Siegel per Klick auf die Symbole wählen, Anzahl, Größe, Blinken, Ausrichtung, Warnungen
- **Deutsch und Englisch** – automatisch nach Spielsprache oder selbst gewählt

## Installation

**CurseForge-App (empfohlen):** nach „Paladin Seals“ suchen, Spielversion *WoW Forever* wählen, installieren.

**Von Hand:**
1. Den Ordner **`SiegelHelfer`** aus diesem Repository (oder aus der Zip-Datei von CurseForge) nach
   `World of Warcraft\_forever_\Interface\AddOns\` kopieren.
   Wichtig: Der Ordner muss genau `SiegelHelfer` heißen – also nicht den ganzen Repository-Ordner kopieren.
2. In der Charakterauswahl unter **AddOns** „Siegel-Helfer“ aktivieren.
3. Mit einem Paladin einloggen, `/siegel` eingeben und die Siegel auswählen. Mit „Fenster sperren“ machst du die Anzeige fest.

Für andere Klassen bleibt das Addon inaktiv. Einstellungen werden pro Charakter gespeichert.

## Befehle

| Befehl | Wirkung |
|---|---|
| `/siegel` (oder `/seals`, `/sh`) | Einstellungsmenü öffnen/schließen |
| `/siegel slot 3 furor` | Siegel in einen Slot legen (`licht`, `weisheit`, `recht`, `kreuz`, `gerecht`, `befehl`, `furor`) |
| `/siegel anzahl 4` | Anzahl der Slots (1–7) (`count`) |
| `/siegel sperren` / `/siegel entsperren` | Fenster festmachen / verschiebbar machen (`lock` / `unlock`) |
| `/siegel groesse 50` | Symbolgröße 24–80 (`size`) |
| `/siegel blinken 3` | Blinken ab Sekunden 1–10 (`flash`) |
| `/siegel test` | Vorschau: Slot 1 läuft 8 Sekunden, mit vollen Stapeln und Hinweis |
| `/siegel stapel an` / `aus` / `1-3` | Stapel-Anzeige von Entfesselter Zorn, Wechseln ab 1–3 Stapeln (`stacks`) |
| `/siegel schwung` | Schwungbalken an/aus (`swing`) |
| `/siegel seite links` / `rechts` | Siegel-Bogen links oder rechts (`side`) |
| `/siegel leiste` | Siegel-Leiste an/aus, der Bogen bleibt (`bar`) |
| `/siegel tempo` | Siegel-Paar nach Waffentempo an/aus (`speed`) |
| `/siegel lautstaerke 50` | Glocke mit 10–100 % Lautstärke (`volume`) |
| `/siegel ton` | Nächsten Warnton wählen (`sound`) |
| `/siegel minimap` / `minimap reset` | Minimap-Knopf aus/an bzw. zurücksetzen |
| `/siegel echo` | Zeigt, was das Addon über die Echo-Buffs weiß (Fehlersuche) |
| `/siegel sprache auto` / `de` / `en` | Sprache des Addons (`language`) |
| `/siegel status` | Zeigt, was erkannt wird (Fehlersuche) |
| `/siegel reset` | Alles zurücksetzen |
| `/siegel hilfe` | Alle Befehle im Chat (`help`) |

Tasten belegen: Menü → Tastaturbelegung → AddOns → Siegel-Helfer (alle Slots und Richturteil).

## Bilder

<p align="center">
  <img src="screenshots/04-siegel-bogen.png" alt="Siegel-Bogen" width="720"><br>
  <img src="screenshots/05-bogen-links-rechts.png" alt="Bogen links oder rechts" width="720"><br>
  <img src="screenshots/01-stapel-wechsel-hinweis.png" alt="Stapel und Wechsel-Hinweis" width="720"><br>
  <img src="screenshots/02-einstellungsmenue.png" alt="Einstellungsmenü" width="350">
  <img src="screenshots/03-settings-menu-english.png" alt="Settings menu (English)" width="350">
</p>

## Fehler melden

Bitte im Forum **#bug-reports** auf unserem [Discord](https://discord.gg/uEaAeNwx8R) – mit der Fehlermeldung und der Ausgabe von `/siegel status`.

---

## English

**New in 1.4.0: a smooth seal arc next to your character** (left or right, mirrored) with the remaining time, the swing timer inside, the Echo with stacks and two clickable seals (main seal in the middle, switch seal on top); exact seal time in combat, hits detected from the target's combat events, an optional seal pair by weapon speed and a chime with its own volume. The seal bar can be turned off. Your seals as clickable slots: click to cast, the active seal shows its **remaining time** and **flashes before it runs out** (optional sound). In combat you get a **"NO SEAL!" warning**, and a **Judgement button** glows when Judgement is ready. Supports every WoW Forever seal including **Seal of Fury**, 1–7 slots, horizontal or vertical. **Retribution with Unsealed Wrath:** the seal slots show your echo stacks (up to 3, also in combat), a **swap hint** tells you when to switch seals to release them, and a **swing bar** in your seal's color shows your next swing. Choose your warning sound or use your own `Warnton.ogg`. Minimap button and an entry under Esc > Options > AddOns. Type `/seals` in game (`/seals help` for all commands). Language follows your game client or can be set to German/English. Copy the **`SiegelHelfer`** folder into `Interface\AddOns`. Help, bugs & ideas: **[Discord](https://discord.gg/uEaAeNwx8R)**.

## Projekt

| Datei | Inhalt |
|---|---|
| `SiegelHelfer/SiegelHelfer.toc` | Addon-Beschreibung für WoW |
| `SiegelHelfer/SiegelHelfer.lua` | Das komplette Addon |
| `SiegelHelfer/Bindings.xml` | Tastaturbelegung |
| `SiegelHelfer/Logo.tga` | Symbol in der Addon-Liste |
| `CHANGELOG.md` | Änderungen je Version |
| `media/`, `screenshots/` | Logo, Banner und Bilder |

Autor: Goromier · Lizenz: MIT (siehe `LICENSE`)

Weitere Addons von uns: [BeuteBuch](https://github.com/Goromier/BeuteBuch) · [Paladin Healer](https://github.com/Goromier/PaladinHealer) · [Paladin Debuffer](https://github.com/Goromier/PaladinDebuffer)
