# VoiceFlow — Lokale Mac-Diktier-App (Design)

**Datum:** 2026-06-02
**Status:** Approved nach Feasibility-Research, bereit für Implementierungsplan

## Ziel

Eine selbstgebaute, kostenlose Alternative zu Wispr Flow / Voice Ink: per Hotkey
sprechen, lokal transkribieren, per lokalem LLM aufräumen, in das fokussierte
Textfeld tippen. Verteilung über eine eigene Download-Website (URL aufrufen,
Button klicken, `.dmg` laden).

Auslöser: kommerzielle Tools kosten Abo; alle Bausteine sind als Open Source
gratis.

## Constraints & Kontext

- **Zielplattform:** macOS Apple Silicon (Sequoia 15.x / Tahoe 26).
- **Verteilung:** Eigene Download-Website (Vercel-Static-Seite) + `.dmg` gehostet
  auf dem eigenen Contabo/Caddy hinter Cloudflare. **Nicht** über GitHub-Releases-UI.
- **Build-Umgebung:** Code wird auf einem nicht-Mac-Rechner geschrieben.
  Mac-Build läuft auf GitHub-Actions `macos-15`-Runner (arm64). Repo public →
  CI-Minuten gratis.
- **Komplett lokal/offline:** keine Cloud-APIs, 0 € laufende Kosten, Audio
  verlässt den Rechner nie.
- **Kein Apple-Developer-Account.** Daraus folgen harte Konsequenzen — siehe
  Abschnitt "Signierung & Distribution".

## Entschiedene Optionen

| Frage | Entscheidung |
|---|---|
| Plattform | macOS Apple Silicon |
| Transkription | Lokal, whisper.cpp, large-v3-turbo, Metal |
| Cleanup | Ja, lokaler LLM |
| Cleanup-Backend | Lokal, llama.cpp + Qwen2.5-3B-Instruct GGUF |
| Trigger | Hold (gedrückt halten) + Tap-to-Lock |
| Hotkey | Konfigurierbar; Default-Vorschlag `fn` oder rechte `cmd` |
| Verpackung | Native Swift SwiftUI Menüleisten-App |
| Modelle | Werden beim ersten Start heruntergeladen, **nicht** ins `.dmg` gepackt |
| Distribution | Eigene Download-Website + selbst-gehostetes `.dmg` |
| Signierung | Ad-hoc deep-signiert (gratis, in CI); **keine** Notarisierung |

## Stack

- **Native Swift / SwiftUI** Menüleisten-App
- **whisper.cpp** (large-v3-turbo, Metal embedded) — Binary in
  `VoiceFlow.app/Contents/Resources`
- **llama.cpp** + Qwen2.5-3B-Instruct GGUF — Binary in Resources, Modell extern
- Modelle (~1.5 GB Whisper + ~2 GB LLM) werden beim ersten Start heruntergeladen
  → schlankes `.dmg` (~30 MB)

## Architektur

Sieben isolierte Komponenten, jede mit genau einem Job und einer klaren
Schnittstelle.

| # | Komponente | Aufgabe | Schnittstelle |
|---|---|---|---|
| 1 | **HotkeyController** | CGEventTap auf konfigurierte Taste, Hold-vs-Tap-Lock-State-Machine | feuert `onStart` / `onStop` |
| 2 | **Recorder** | Mikro → WAV via AVAudioEngine | `start()` / `stop() → wavURL` |
| 3 | **Transcriber** | WAV → Rohtext, ruft whisper.cpp-Binary | `transcribe(wav) → String` |
| 4 | **Cleaner** | Rohtext → sauber, ruft llama.cpp mit fixem Prompt | `clean(text) → String` |
| 5 | **Injector** | Text → Clipboard → Cmd+V ins aktive Feld | `inject(text)` |
| 6 | **SettingsStore** | Hotkey, Sprache, Cleanup an/aus, Prompt, Modellwahl, Launch-at-Login | persistiert in UserDefaults |
| 7 | **MenuBarUI** | Statusicon (idle / Aufnahme / denkt), Settings-Fenster, Onboarding | — |

### Isolation

- **HotkeyController** kennt nur Tasten-Events; weiß nichts von Audio oder Text.
- **Recorder / Transcriber / Cleaner / Injector** bilden eine lineare Pipeline,
  jede Stufe nimmt das Ergebnis der vorigen, gibt eines weiter. Jede einzeln
  testbar.
- **SettingsStore** ist die einzige Quelle für Konfiguration.

## Datenfluss

```
Taste runter → Recorder.start, Icon = Aufnahme
Taste hoch   → war es ein kurzer Tap? → Lock-Mode (Aufnahme läuft weiter bis nächster Tap)
             → sonst → Recorder.stop
Stop → wav → Transcriber → Rohtext → Cleaner → sauberer Text → Injector → getippt
       Icon zurück auf idle
```

## Settings-Fenster

- Hotkey-Picker (Tastenkombination frei wählbar)
- Sprache: DE / EN / auto
- Cleanup an/aus
- Cleanup-Prompt editierbar (Default: "Räume den diktierten Text auf: entferne
  Füllwörter und Wiederholungen, setze korrekte Interpunktion, erfinde nichts
  hinzu und ändere den Sinn nicht. Gib nur den bereinigten Text zurück.")
- Whisper-Modell wählbar (turbo / large / small als Speed-vs-Qualität-Optionen)
- Button "Modelle neu laden / herunterladen"
- Launch-at-Login-Toggle

## Error-Handling

- Leeres oder zu kurzes Audio → still verwerfen, kein Paste.
- whisper-Fehler → Menüleisten-Notification, nichts tippen.
- Cleaner-Timeout (>4 s) oder Fehler → **Fallback: Rohtext trotzdem tippen**.
- Clipboard wird vor dem Paste gesichert und danach wiederhergestellt.
- Erststart: Mikrofon- + Accessibility-Permission abfragen.

## First-Run / Onboarding

1. Permissions erklären (Mikrofon, Accessibility) und anfordern.
2. Modelle herunterladen mit Fortschrittsbalken.
3. Fertig — Hinweis auf den Default-Hotkey.

## Signierung & Distribution (überarbeitet nach Research)

### Signierung in CI — MANDATORY

Apple Silicon startet **keine** vollständig unsignierten arm64-Binaries. Lösung:
Ad-hoc Deep-Signierung in CI, gratis, ohne Apple-Account:

```bash
codesign --force --deep --sign - VoiceFlow.app
```

Das `--deep` ist Pflicht, damit die eingebetteten whisper-cli- und
llama-cli-Binaries mitsigniert werden. Ohne `--deep` startet die App, aber
macOS killt die Helper-Prozesse zur Laufzeit.

### Gatekeeper-Realität

Die App ist signiert (ad-hoc), aber **nicht notarisiert** (geht nicht ohne
99-$-Account). Beim Download aus dem Browser bekommt das `.dmg` das
`com.apple.quarantine`-Attribut → Gatekeeper-Block beim ersten Start.

Der klassische Rechtsklick→Öffnen-Trick ist **seit Sequoia entfernt**. Es gibt
nur noch zwei realistische Pfade:

**Empfohlener Pfad — Terminal (ein Befehl):**
```bash
xattr -dr com.apple.quarantine /Applications/VoiceFlow.app
```
Danach öffnet die App per Doppelklick, keinerlei Dialoge mehr.

**Fallback-Pfad — GUI:**
1. Doppelklick → "kann nicht geöffnet werden" → Dialog schließen.
2. Systemeinstellungen → Datenschutz & Sicherheit → ganz unten "Trotzdem öffnen".
3. Zweiter Warndialog → bestätigen.
4. Admin-Passwort eingeben.

### Hosting

- **Download-Website:** statische Single-Page auf **Vercel**, free tier.
  Hero + Download-Button + die zwei Öffnen-Anleitungen prominent.
- **`.dmg`-Hosting:** auf dem eigenen **Contabo + Caddy**, hinter Cloudflare.
  Stable URL z. B. `https://download.voiceflow.tobi/VoiceFlow-latest.dmg`.
- **CI-Upload:** GitHub-Actions-Job pusht das frische `.dmg` per `scp`/`rsync`
  über SSH an die Contabo-Box. Die URL ist immer `…/VoiceFlow-latest.dmg`,
  so dass der Download-Button nie geändert werden muss.

### Bewusst NICHT im Scope

- Notarisierung (kostet 99 $/Jahr).
- Homebrew-Cask (Homebrew 5.0 lehnt nicht-notarisierte Casks ab Sept 2026 ab).
- Auto-Updates (Sparkle etc.) in v1.
- Universal Binary für Intel-Macs.
- Multi-Plattform.
- Wörterbuch/Custom-Vocabulary in v1.
- Diktat-History/Verlauf in v1.

## Build-Pipeline (Überblick)

GitHub-Actions Workflow auf `macos-15`:

1. Checkout Repo + Submodules (whisper.cpp, llama.cpp gepinnt).
2. `xcode-select` auf gepinnte Xcode-Version.
3. Build whisper.cpp und llama.cpp: `cmake -DGGML_METAL=ON
   -DGGML_METAL_EMBED_LIBRARY=ON …` (Metal-Shader landen im Binary, kein
   `.metallib`-File nötig).
4. `xcodebuild` der Swift-App mit `CODE_SIGN_IDENTITY=-` `CODE_SIGNING_REQUIRED=NO`.
5. Whisper-/llama-Binaries in `VoiceFlow.app/Contents/Resources` kopieren.
6. `codesign --force --deep --sign - VoiceFlow.app` (nach allem Kopieren).
7. `create-dmg --skip-jenkins …` → `VoiceFlow.dmg` mit drag-to-Applications-Layout.
8. `scp` an Contabo nach `…/VoiceFlow-latest.dmg`.
