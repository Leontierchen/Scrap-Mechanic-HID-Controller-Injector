# 🎮 Scrap Mechanic HID Controller Injector

[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011-0078D6?logo=windows&logoColor=white)](https://github.com/Leontierchen/Any-Controller-to-json-Readout)
[![Python](https://img.shields.io/badge/Python-3.11%2B-3776AB?logo=python&logoColor=white)](https://www.python.org/)
[![UI](https://img.shields.io/badge/GUI-PyQt6-41CD52?logo=qt&logoColor=white)](https://pypi.org/project/PyQt6/)
[![SDL_GameControllerDB](https://img.shields.io/badge/Mappings-SDL__GameControllerDB-00D2FF)](https://github.com/mdqinc/SDL_GameControllerDB)
[![Releases](https://img.shields.io/github/v/release/Leontierchen/Any-Controller-to-json-Readout?color=00a8cc&label=Release)](https://github.com/Leontierchen/Any-Controller-to-json-Readout/releases)

**Nutze nahezu jedes USB-HID-Gerät, Lenkrad, Joystick, Gamepad, Saitek Side Panel oder deine 3Dconnexion SpaceMouse direkt in *Scrap Mechanic* – ohne Input-Lag!**

> [!IMPORTANT]
> **Benötigte Steam-Workshop-Mod:** Diese App funktioniert nur zusammen mit der **[HID Controller Injector Mod im Steam Workshop](https://steamcommunity.com/sharedfiles/filedetails/?id=3848141078)**.

[![Direkt-Download (Windows)](https://img.shields.io/badge/Download-Windows%20App%20(Latest)-00a8cc?style=for-the-badge&logo=windows&logoColor=white)](https://github.com/Leontierchen/Scrap-Mechanic-HID-Controller-Injector/releases/download/v1.0/Scrap-Mechanic-HID-Controller-Injector_v1.0.zip)
[![Steam Workshop Mod](https://img.shields.io/badge/Steam%20Workshop-Mod%20abonnieren-1b2838?style=for-the-badge&logo=steam&logoColor=white)](https://steamcommunity.com/sharedfiles/filedetails/?id=3848141078)

## 📖 Was ist der HID Controller Injector?

Standardmäßig bietet *Scrap Mechanic* nur stark eingeschränkte Controller-Unterstützung. Mit dem **Scrap Mechanic HID Controller Injector** verbindest du beliebig viele Eingabegeräte gleichzeitig mit deiner Mod-Welt:

* **Gamepads \& Controller** (Xbox, PlayStation, Switch Pro, generische USB-Pads über automatische SDL-GameControllerDB-Erkennung)
* **3Dconnexion SpaceMouse** (alle 6 Freiheitsgrade: X, Y, Z, Pitch, Roll, Yaw + Tasten)
* **Logitech / Saitek Heavy Equipment Side Panel** (alle 28 Tasten \& 6 Achsen nativ per USB-HID ausgelesen)
* **Lenkräder, Pedale, Flight-Sticks \& Button-Boxen** (inklusive interaktivem Kalibrierungs-Assistenten)

Dank der **Hybrid-Architektur (JSON-Layout + direkter RAM-Stream)** werden Metadaten einmalig abgeglichen, während alle Live-Achsen und Tastenwerte in Echtzeit (`\~125 Hz`) direkt in den Arbeitsspeicher von `ScrapMechanic.exe` geschrieben werden – komplett ohne ständige Festplatten-Schreibzugriffe.

## ✨ Funktionen im Überblick

### 🖥️ Für Anwender \& Spieler

* **Plug \& Play mit Auto-Mod-Erkennung:** Findet deinen Steam-Workshop-Mod-Ordner (`387990`) oder lokalen *Scrap Mechanic*-Mod-Ordner vollautomatisch über die Windows-Registry und Steam-Bibliotheken.
* **Live-Vorschau in der App:** Sieh sofort alle erkannten Achsen (bipolar `-1.00 .. +1.00` und unipolar `0.00 .. 1.00`) sowie gedrückte Buttons in Echtzeit.
* **Pro-Gerät Deadzone-Regler:** Stelle für jedes angeschlossene Gerät individuell eine Totzone (`0.00` bis `0.50`) per Schieberegler ein.
* **Achsen-Split mit einem Klick (`⫼` / `⫿`):** Teile eine 2-Wege-Achse (z. B. kombinierte Gas-/Bremspedale oder einen Stick) direkt auf der Hauptoberfläche in zwei unabhängige 1-Wege-Achsen (`\_pos` / `\_neg`) auf – und füge sie jederzeit wieder zusammen.
* **Interaktiver Kalibrierungs-Wizard:**

  * Misst automatisch die Neutral-/Ruheposition aller Achsen und Buttons.
  * Erkennt selbstständig 1-Wege-Achsen (Pedale/Trigger), 2-Wege-Achsen und Mehrweg-Schalter (z. B. Drehregler/Stufenschalter auf einer Achse als virtuelle Buttons).
  * Ermöglicht das freie Umbenennen jedes Eingangs für eine saubere Übersicht im Spiel.
* **9 Sprachen integriert:** Deutsch, English, Русский, 日本語, 中文 (简体), Українська, Français, Español, Italiano (automatische Erkennung der Systemsprache + Umschalter oben rechts).
* **Integrierter Auto-Updater:** Prüft beim Start auf neue GitHub-Releases und installiert Updates für die `.exe`-Version automatisch im Hintergrund.

## 🚀 Schnellstart (Für Anwender)

1. **Mod im Spiel abonnieren / installieren:**
Stelle sicher, dass die zugehörige *Scrap Mechanic*-Mod (*Leon's HID Controller*) abonniert oder im lokalen Mod-Ordner installiert ist.
2. **Injector herunterladen \& starten:**
Lade die aktuelle `.exe` aus den [GitHub Releases](https://github.com/Leontierchen/Scrap-Mechanic-HID-Controller-Injector/releases) herunter und starte das Programm.

> \*\*Hinweis:\*\* Falls Windows oder dein Antivirenprogramm beim Zugriff auf den Spielspeicher (`ReadProcessMemory` / `WriteProcessMemory`) blockiert, starte den Injector als \*\*Administrator\*\*.

3. **Pfad prüfen (optional):**
Oben in der App wird der erkannte Pfad zur `controller\_data.json` angezeigt. Wurde der Mod-Ordner automatisch gefunden, musst du hier nichts ändern.
4. **Geräte prüfen \& kalibrieren:**

   * Schließe deine Controller an – sie erscheinen automatisch als Karten in der Liste.
   * Nutze das grüne Häkchen oben links auf einer Karte, um ein Gerät für *Scrap Mechanic* zu aktivieren oder zu ignorieren.
   * Klicke bei Bedarf auf **`⚙ Kalibrierung`**, um Achsen einzulernen oder umzubenennen.
5. **Spiel starten \& Welt laden:**
Sobald `ScrapMechanic.exe` läuft und eine Welt mit der Mod geladen ist, wechselt die Statusanzeige oben rechts auf **`RAM-Stream aktiv ✓`**. Jetzt kannst du deine Controller-Achsen und Buttons direkt am HID-Controller-Block im Spiel zuweisen!

## 🛠️ Installation aus dem Quellcode (Für Entwickler)

Wenn du das Tool direkt über Python starten oder selbst weiterentwickeln möchtest:

### Voraussetzungen

* **Windows 10 / 11** (64-Bit)
* **Python 3.10** oder neuer

### Abhängigkeiten installieren \& starten

```
# Repository klonen
git clone https://github.com/Leontierchen/Scrap-Mechanic-HID-Controller-Injector.git
cd Scrap-Mechanic-HID-Controller-Injector

# Benötigte Pakete installieren
pip install PyQt6 pygame hidapi

# Anwendung starten
python main.py

```

*(Hinweis: Passe `main.py` ggf. an den Dateinamen deines Hauptskripts an.)*

### Projektstruktur

|Datei / Ressource|Aufgabe|
|-|-|
|`main.py` *(Hauptskript)*|PyQt6-Oberfläche, Geräte-Auslese (`pygame` + `hidapi`), Kalibrierungs-Wizard, SDL-DB-Sync und RAM-Bridge|
|`language.py`|Mehrsprachigkeits-System (`tr()`) mit 9 Sprachen und automatischer Locale-Erkennung|
|`updater.py`|GitHub-Release-Check und fensterloser Selbst-Updater für kompilierte PyInstaller-Builds|
|`bridge\_config.json`|Automatisch erzeugte Konfigurationsdatei (Sprache, Ausgabepfad, Deadzones, aktive Geräte, Kalibrierungsprofile)|
|`gamecontrollerdb.txt`|Lokal zwischengespeicherte Community-Controller-Datenbank (`SDL\_GameControllerDB`)|
|`controller\_data.json`|Metadaten-Schnittstelle im Mod-Ordner (Geräte- \& Slot-Mapping für Lua)|

## ⚙️ Technische Architektur (Under the Hood)

Um maximale Geschwindigkeit bei minimaler CPU- und I/O-Last zu erreichen, arbeitet die Bridge zweistufig:

### 1\. Metadaten-Sync (`controller\_data.json`)

Nur wenn sich die Geräteanzahl, Namen, Achsen-/Button-Belegungen oder Kalibrierungsprofile ändern, schreibt die Bridge die Struktur in `controller\_data.json` und erhöht `layout\_version`:

```
{
  "mode": "ram\_hybrid",
  "target\_process": "ScrapMechanic.exe",
  "controller\_count": 1,
  "layout\_version": 2,
  "controllers": \[
    {
      "id": "spacemouse\_0",
      "name": "SpaceMouse Wireless",
      "axis\_count": 6,
      "button\_count": 2,
      "controls": \[
        { "id": "x", "name": "x", "type": "axis", "slot": 4 }
      ]
    }
  ]
}

```

### 2\. Direkter RAM-Stream (`INPUT\_BUFFER`)

Ein Hintergrund-Thread (`ScrapMechanicMemoryBridge`) durchsucht committete `PAGE\_READWRITE`-Speicherregionen von `ScrapMechanic.exe` nach der 64-Bit-Double-Signatur der Lua-Tabelle `INPUT\_BUFFER` (unterstützt sowohl `8`-Byte- als auch `16`-Byte-Table-Strides):

|Lua-Index|Inhalt|Beschreibung|
|-|-|-|
|`\[1]`|`1337420.6912345`|`LUA\_MAGIC\_A` (Start-Signatur)|
|`\[2]`|`9876543.2109876`|`LUA\_MAGIC\_B` (Zweite Prüf-Signatur)|
|`\[3]`|`layout\_version`|Synchronisationszähler für Layout-Änderungen|
|`\[4 .. 259]`|`float` Werte (`256` Slots)|Live-Achsenwerte (`-1.0 .. 1.0`) \& Buttons (`0.0` / `1.0`)|
|`\[260]`|`5551234.8765432`|`LUA\_MAGIC\_END` (End-Signatur)|

Sobald der Puffer gefunden und verifiziert wurde, werden geänderte Eingabewerte alle `\~8 ms` direkt per `WriteProcessMemory` in den RAM geschrieben.

## ❓ Häufige Fragen \& Problemlösung

## 📄 Lizenz \& Mitwirken

* **Repository:** [Leontierchen/Scrap-Mechanic-HID-Controller-Injector](https://github.com/Leontierchen/Scrap-Mechanic-HID-Controller-Injector)
* Fehler gefunden oder Ideen für weitere native HID-Geräte? Erstelle gerne ein **Issue** oder einen **Pull Request** auf GitHub!

