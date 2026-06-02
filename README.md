# VoiceFlow

Lokale, kostenlose Mac-Diktier-App — DIY-Alternative zu Wispr Flow / Voice Ink.

> **Status:** Phase 1 — Distribution-Pipeline. Die App startet, zeigt ein Icon
> in der Menüleiste, kann aber noch nichts. Aufnahme/Transkription/Cleanup
> kommen in den nächsten Phasen.

## Installation

1. [Neuestes `.dmg` aus den Releases laden](https://github.com/Blankenagelallgemein/voiceflow/releases/latest).
2. `.dmg` öffnen, **VoiceFlow.app** in den **Programme**-Ordner ziehen.
3. Terminal öffnen, **einmal** ausführen:

   ```bash
   xattr -dr com.apple.quarantine /Applications/VoiceFlow.app
   ```

4. VoiceFlow aus dem Programme-Ordner starten — Icon erscheint in der Menüleiste.

### Warum der Terminal-Schritt?

VoiceFlow ist nicht notariell beglaubigt (würde 99 $/Jahr Apple-Developer-Gebühr
kosten). Der `xattr`-Befehl entfernt das macOS-Quarantäne-Flag, das bei
Browser-Downloads automatisch gesetzt wird. Ohne den Befehl müsstest du jedes
Mal durch *Systemeinstellungen → Datenschutz & Sicherheit → Trotzdem öffnen*.

## Architektur

Siehe [docs/design.md](docs/design.md).

## Lokal bauen

```bash
./scripts/make-app.sh        # erzeugt dist/VoiceFlow.app
./scripts/make-dmg.sh        # erzeugt dist/VoiceFlow-0.0.0-dev.dmg (braucht create-dmg)
open dist/VoiceFlow.app      # zum Testen ohne DMG
```

Voraussetzungen: macOS 13+, Apple Silicon, Swift 5.9+, optional
`brew install create-dmg` für die DMG-Erstellung.

## Release

```bash
git tag v0.1.0
git push origin v0.1.0
```

GitHub Actions baut die `.app`, packt sie in ein `.dmg` und erstellt
automatisch ein GitHub-Release.
