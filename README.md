# CC ME SYSTEM für Tekkit SMP

Ein ME-ähnliches Lagersystem mit Touchscreen, Suche, Lagerbestand, automatischer Rezeptplanung und bis zu 64 parallel arbeitenden Crafty Turtles. Für Minecraft 1.12.2, Tekkit SMP 1.0.5, CC:Tweaked 1.89.2 und Plethora 1.2.3 entwickelt.

**Version 1.5**: Maximale Batch-Groessen, automatische Rueckgabe von Crafting-Resten und zentrales Worker-Update über einen gemeinsamen Floppy-Disk-Drive; 7.690 Rezeptvarianten für 6.135 unterschiedliche Items. Sonderrezepte mit mehreren Items pro Crafting-Slot (z. B. Plasma Core) werden unterstützt. Die Oberfläche im Spiel ist Englisch.

## 1. Was du brauchst

- Einen Advanced Computer (Host).
- Einen Advanced Monitor, empfohlen 8 Blöcke breit × 6 Blöcke hoch.
- Crafty Turtles oder Advanced Crafty Turtles (1–64). Sie brauchen einen Crafting Table als Upgrade; für stationäres Crafting ist kein Treibstoff erforderlich.
- Wired Modem Blocks und Networking Cable für Host, Monitor, Turtle-Peripherie und alle kompatiblen Inventare. Die Modems müssen aktiviert sein (roter Verbindungsindikator). An jedem Computer/Turtle muss ein Wired Modem direkt erreichbar sein.
- Mindestens ein Materiallager und eine separate Ausgabekiste. Optional weitere Zwischenlager.
- **Für zentrale Updates:** genau einen zusätzlichen Disk Drive, ein Wired Modem und eine leere Floppy Disk (keine Musikschallplatte).

Nutze ein eigenes, privates Kabelnetz. Verbinde keine fremden Computer mit deinem Update- oder Crafting-Netz.

```text
Advanced Monitor
       |
   HOST Computer ---- Wired Network ---- Storage Chests / Black Hole Units
                           |           --- Input / Buffer / Output
                           |           --- Crafty Turtles 1–64
                           |           --- Disk Drive (nur für Updates)
```

Der Host steuert die Item-Transfers. Derselbe `storage.lua`-Code läuft auf allen Turtles im Worker-Modus. Die Rezept-Datenbank liegt **nur auf dem Host**.

## 2. Neuinstallation auf dem Host

1. Verbinde alle Geräte mit dem Wired Network. Aktiviere die Modems per Rechtsklick. Mit `peripherals` kannst du die erkannten Gerätenamen ansehen.
2. Lade die folgenden Dateien auf den Host (über das Computer-Dateisystem oder per `wget`, falls HTTP/GitHub serverseitig verfügbar ist):

   ```text
   wget https://raw.githubusercontent.com/Aziankevvv/CC-ME-SYSTEM/main/storage.lua storage.lua
   wget https://raw.githubusercontent.com/Aziankevvv/CC-ME-SYSTEM/main/storage_recipes.db storage_recipes.db
   ```

3. Gib `id` ein und notiere die Computer-ID des Hosts, z. B. **6742**.
4. Öffne das Setup:

   ```text
   storage setup
   ```

   Wähle die separate Output-Kiste aus, anschließend deine Materiallager. Wähle die Turtles (bei einem ausschließlich eigenen Netzwerk mit `ALL`) und den Advanced Monitor. Das Setup speichert `storage_config`.
5. Auf neuen Turtles installiere einmalig `storage.lua`. Starte den Worker mit der **ID deines eigenen Hosts**:

   ```text
   storage turtle 6742
   ```

   Damit eine erstmals installierte Turtle automatisch startet, erstelle auf ihr mit `edit startup.lua` diese Datei:

   ```lua
   sleep(5)
   while true do
       shell.run("storage", "turtle", "6742")
       sleep(5)
   end
   ```

   Ersetze 6742 durch deine Host-ID. Speichere und starte die Turtle neu. Bereits eingerichtete alte Worker können mit Abschnitt 3 zentral auf den aktuellen Stand gebracht werden.
6. Kontrolliere auf dem Host:

   ```text
   storage workers
   storage status
   ```

   Starte anschließend das Menü mit `storage`.

## 3. Alle bestehenden Turtles zentral aktualisieren (ohne 64 Turtles anzuklicken)

> Wichtig: Erst den Host auf die neue Version bringen. Ein gewöhnliches Wired Modem kann zwar andere Computer neu starten, aber nicht deren lokale Dateien direkt überschreiben. Version 1.5 nutzt deshalb die normale **Disk-Startup-Funktion** von ComputerCraft. Das funktioniert auch mit den bisherigen 1.2-Workern, sofern das Server-Setup den gemeinsamen Disk-Startup zulässt. Ein einzelner Test ist vor dem ersten ALL-Update empfohlen.

### A – Host aktualisieren

1. Warte, bis kein Crafting-Job mehr läuft, und beende das Menü.
2. Sichere die vorhandenen Programm- und Datenbankdateien auf deinem PC. Ersetze `storage.lua` auf dem Host durch die neue Datei. **storage_config**, **storage_learned.db** und die bisherige Worker-Startup-Datei nicht löschen.
3. Falls du die 7.690-Rezepte-Datenbank aus Version 1.3 noch nicht installiert hast, ersetze auch `storage_recipes.db`. Sie hat sich bei Version 1.5 nicht geändert.
4. Prüfe `storage status`: Die Version muss **1.5 Maximum Craft Batches / 64 Workers** anzeigen.

Falls dein bisheriger Host-Code als `startup.lua` statt `storage.lua` gespeichert ist, ersetze genau diese Host-Datei; verwende in den Beispielen `startup` statt `storage`. Auf Turtles bleibt weiterhin die Worker-Datei `storage.lua`. Die Worker-Startup-Datei ist ein eigener, kleiner Starter.

**Speicherplatz:** Die Host-Lua und die Rezept-Datenbank belegen zusammen bereits über 850 KB. Lege Sicherungen außerhalb des Minecraft-Computers ab, damit das 1-MB-Dateilimit nicht überschritten wird. `wget` überschreibt vorhandene Dateien nicht. Lösche alte Programme erst, wenn du eine gesicherte Kopie hast.

### B – Gemeinsamen Disk Drive anschließen

1. Platziere einen normalen **Disk Drive** irgendwo an deinem vorhandenen privaten Wired Network.
2. Platziere/aktiviere einen Wired Modem Block am Drive und verbinde das Kabel mit demselben Netz wie die Turtles.
3. Lege eine **komplett leere, beschreibbare Floppy Disk** ein. Verwende keine Disk mit Bankdaten, bestehenden Dateien oder Programmen.
4. Führe auf dem Host aus:

   ```text
   storage updatedrives
   ```

   Beispiel-Ausgabe: `drive_17 -> disk (125000 bytes free)`. Benutze den tatsächlich angezeigten Namen, nicht blind die Beispielnummer.

### C – Erst eine Turtle testen

Stelle sicher, dass alle Turtles leer sind und kein Crafting läuft. Für einen Test mit Computer-ID 6939 und Drive `drive_17`:

```text
storage updateworkers drive_17 6939
```

Bestätige mit `YES`. Der Host komprimiert seinen aktuellen Programmcode auf die Floppy Disk, legt ein temporäres Startup-Programm nur für die gewählten Computer-IDs ab, startet die ausgewählte Turtle neu und prüft, ob sie den neuen Build meldet. Das alte Programm bleibt als lokale Sicherung erhalten. Die Host-Datei wird nicht an eine andere Turtle gesendet, die nicht ausgewählt wurde.

Warte auf `Verified updated: 1 / 1`. Kontrolliere zusätzlich mit `storage workers`, dass diese Turtle `+ counted / 1.5 Maximum Craft Batches / 64 Workers` meldet.

### D – Alle 64 auf einmal aktualisieren

```text
storage updateworkers drive_17 ALL
```

Bestätige mit `YES`. Der Host aktualisiert die zuvor als leer und erreichbar bestätigten Worker in Gruppen von acht, ohne dass du die Turtles einzeln öffnen musst. Er zeigt die bestätigte Anzahl und Computer-IDs an. Am Ende sollte `Verified updated: 64 / 64` stehen.

Der Host entfernt nur die beiden selbst erstellten Update-Dateien von der Disk. Entnimm trotzdem die Floppy, prüfe `storage workers` und starte erst dann wieder Crafting-Jobs.

**Künftige Updates:** Neue `storage.lua` nur auf dem Host installieren, dieselbe leere Floppy einsetzen und den Update-Befehl erneut ausführen. Die Rezept-Datenbank bei Bedarf separat auf dem Host aktualisieren.

### Falls eine Turtle nicht aktualisiert wird

- Prüfe, ob sie bei `storage workers` erscheint und leer ist. Nicht antwortende oder nicht leere Worker werden nicht neu gestartet.
- Die Disk muss über das Kabelnetz tatsächlich von der Turtle erkannt und beim Booten gemountet werden. ComputerCraft muss den Disk-Startup erlauben (`shell.allow_disk_startup` ist standardmäßig aktiv). Serverspezifische Einschränkungen oder verspätetes Mounten können das verhindern. Ändere keine Server-Sicherheitseinstellungen ohne Zustimmung des Serverbetreibers.
- Wenn der Einzeltest scheitert, **ALL nicht ausführen**. Entferne zuerst die Floppy. Falls Disk-Startup serverseitig nicht verfügbar ist, müssen alte Worker einmal lokal oder durch einen autorisierten Serveradministrator aktualisiert werden.
- Die vorherige Worker-Datei wird als `/.storage-worker-update.bak` auf der jeweiligen Turtle gespeichert. Bei einem Fehler kann man sie bei gestopptem Worker nach `storage.lua` zurückkopieren. Die bestehende `startup.lua` bleibt unverändert.
- Wenn ein Update abgebrochen wird, entferne die Floppy und kontrolliere die Turtles vor neuen Crafting-Aufträgen. Der Host akzeptiert nur eine leere Update-Disk. Verwende nötigenfalls eine neue leere Disk.

Das zentrale Verfahren nutzt die [Disk-Startup-Logik von CC:Tweaked 1.89.2](https://github.com/cc-tweaked/CC-Tweaked/blob/v1.12.2-1.89.2/src/main/resources/assets/computercraft/lua/rom/startup.lua) und die [Remote-Mount-Funktion des Wired Modems](https://github.com/cc-tweaked/CC-Tweaked/blob/v1.12.2-1.89.2/src/main/java/dan200/computercraft/shared/peripheral/modem/wired/WiredModemPeripheral.java). Die Boot-Disk und 64 Worker wurden lokal simuliert; der Einzeltest auf dem tatsächlichen Server steht noch aus.

## 4. Lager anschließen und erweitern

Das System nutzt direkte Inventar-Transfers über Plethora. Registriere nur deine Materiallager und halte die Ausgabe getrennt.

Beispiel für Filipp:

| Funktion | Peripheral |
|---|---|
| Input / Rohstoffe | `binniecore:tile_machine_78` |
| Output | `binniecore:tile_machine_77` |
| Zwischenlager | `binniecore:tile_machine_79` bis `_342` |

```text
storage lpoff
storage addstores
storage buffersetup 79 342
storage buffers
storage status
```

`addstores` erkennt neue kompatible Inventare; bestätige die Auswahl. Der Bereich 79–342 ist ein Beispiel für dieses konkrete Netzwerk. Verwende bei anderen Installationen `storage buffersetup` ohne Zahlen und wähle deine eigenen Buffer. Volle Zwischenlager werden übersprungen; fertige Zwischenprodukte bleiben in registrierten Lagern und stehen für Folgeaufträge bereit.

Neue, bereits gestartete Turtles hinzufügen:

```text
storage addworkers ALL
storage workers
```

Einen ProjectE Energy Condenser als Quelle einrichten (MK1 mit exakt konfiguriertem Zielitem, Beispiel Silver Ingot):

```text
storage condenser projecte:condenser_210 ic2:itemmisc@54
```

Das System liest nur den vorgesehenen Condenser-Output, nicht den Brennstoff. Wenn das Zielitem wechselt, muss die Quelle neu konfiguriert werden.

**Logistics Pipes:** Das direkte automatisierte Anfordern über den Request Logistics Pipe scheitert in der genannten Packversion am bekannten ItemIdentifier-Kompatibilitätsfehler. Daher direkte Lageranbindung nutzen und die LP-Anforderungsfunktion deaktiviert lassen, solange der Server-Fix fehlt. LP-Crafting ist nicht erforderlich.

## 5. Bedienung und Autocrafting

Öffne das Menü mit `storage`. Suche nach einem Item, wähle die Menge, dann:

| Button | Bedeutung |
|---|---|
| TAKE | Vorhandenen Bestand entnehmen und nur den fehlenden Teil craften. |
| MAKE | Gewählte Anzahl neu craften; vorhandene Zwischenprodukte können genutzt werden. |
| PLAN | Zutaten und Abhängigkeiten berechnen, ohne Items zu bewegen. |
| IN STOCK | Vorhandene Items anzeigen. |
| QTY HIGH / QTY LOW | Nach Anzahl absteigend / aufsteigend sortieren. |
| A-Z / Z-A | Alphabetisch sortieren. |
| HELP | Befehle und Hilfe öffnen. |

MAKE zeigt die Live-Produktion, ausstehende Rezeptstufen und die tatsächlich ausgelieferte Menge. Bei mehreren Rezeptstufen verteilt der Host unabhängige Arbeit auf verfügbare Turtles.

Beispielbefehle:

```text
storage plan minecraft:stick 64
storage craft minecraft:stick 64
storage take minecraft:stick 64
storage plan ic2:itemmisc@264 1
storage craft ic2:itemmisc@264 1
storage plan advancedsolars:ultimatesolarpanel 1
```

Plasma Core braucht 8 Magnet, 16 Advanced Alloy, 1 Plasma Cell. Jeder aktualisierte 1.5-Worker kann bis zu 16 Plasma Cores pro Auftrag herstellen, wenn alle drei Zutaten entsprechend stackbar sind. Die Batch-Groesse wird bei jedem Rezept anhand der Zutatenslots, Stack-Limits und Ausgabemenge optimiert. Aeltere Counted-Worker machen weiterhin je einen. Uebrige Zutaten und Behaelter gehen in die konfigurierte Output-Kiste (bei Filipp _77), sofern sie Platz hat. Verifizierte Zwischenprodukte bleiben in den Puffern. Nicht verifizierte Ergebnisse werden nicht als ausgeliefert gezaehlt. Bei Timeout oder voller Ausgabe bleiben nicht sicher bewegte Items in der Turtle. Die Sonderrezepte verwenden aktualisierte Worker und prüfen genaue Slotmengen. Normale Rezepte können weiterhin mit alten 1.2-Workern in Batches laufen. Die Datenbank enthält Standard-3×3-Rezepte aus dem tatsächlichen CraftTweaker-Export; NBT-, Maschinen- und andere nicht unterstützte Spezialrezepte sind nicht vollständig enthalten.

## 6. Fehlerdiagnose / wichtige Befehle

| Befehl | Funktion |
|---|---|
| `storage help` | Alle Befehle |
| `storage status` | Version, Rezeptanzahl, Lager, Worker |
| `storage workers` | Online / leer / kompatibel, aktueller Build |
| `storage checkworker 6939` | Inventar eines Workers lesen |
| `storage addstores` | Neue Lager registrieren |
| `storage addworkers ALL` | Bereits laufende Worker ergänzen |
| `storage updatedrives` | Angeschlossene Data Disks auflisten |
| `storage updateworkers drive_17 ALL` | Zentrales Worker-Update |
| `storage pipeline safe` | Standard: geprüfter Batch-Modus |
| `storage pipeline fast` | Experimentelles überlappendes Laden |
| `storage recover 6939` | Nach einem abgefangenen Fehler Items einer gestoppten Turtle ins Lager zurückholen |
| `storage recover` | Alle idle Turtles leeren; Bestätigung nötig |

Bei einem Timeout oder einem nicht leeren Worker nicht einfach den Crafting-Befehl wiederholen. Prüfe zuerst den tatsächlichen Inhalt und nutze `recover` nur wenn keine Produktion läuft. Ergebnisse werden erst nach Überprüfung der tatsächlichen Transfers als geliefert gezählt.

## 7. Dateien

- [storage.lua](storage.lua): gemeinsame Host-/Worker-Anwendung.
- [storage_recipes.db](storage_recipes.db): aktuelle komprimierte Rezept-Datenbank, nur Host.
- [startup.lua](startup.lua): Worker-Autostart-Beispiel, Host-ID anpassen.
- [import_ct_log.py](import_ct_log.py): aktualisierter Python-Importer für einen eigenen CraftTweaker-Export; unterstützt gezählte Zutaten. Vorhandene Datenbank nicht unnötig neu generieren. In Rezepte-Importieren.bat beim Mods-Pfad Enter drücken und den CraftTweaker-Log-Pfad eingeben; der Log-Importer ergänzt die kompakte Datenbank, ohne bisherige Rezepte zu löschen.

**Tests:** Der Planner einschließlich 64 HV Solar Arrays, 64 parallele Worker, Vorratssortierung, Condenser-Zugriff, Plasma-Core-Sonderrezepte und der zentrale Update-Ablauf mit 64 simulierten alten Workern wurden lokal getestet. Die manuelle Plasma-Core-Fertigung wurde im Spiel bestätigt. Die neue automatische Fertigung und der gemeinsame Startup-Disk-Ablauf benötigen noch einen Live-Test auf dem konkreten Minecraft-Server.
