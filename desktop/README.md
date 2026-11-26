# Desktop-App (macOS und Linux)

Procurator Capsularum als App mit eigenem Fenster, ohne Terminal und ohne Browser. Die Hülle ist
[Tauri](https://tauri.app/) (Rust, `src-tauri/`). Sie startet den Server als mitgeliefertes Programm
(PyInstaller, `pc-server.spec`) und zeigt die Oberfläche in einem Fenster. Alles läuft wie sonst auf dem
eigenen Rechner, der Server hört nur auf `127.0.0.1`.

## Bauen

Voraussetzungen: `uv`, Node.js und [Rust](https://rustup.rs), dazu je nach System:

- **macOS:** Xcode-Kommandozeilenwerkzeuge
- **Arch/Omarchy:** `base-devel`, `webkit2gtk-4.1`, `gtk3`, `librsvg`, `openssl`
- **Andere Linux-Systeme:** die [Voraussetzungen von Tauri](https://tauri.app/start/prerequisites/) (ungetestet)

Das Skript baut immer nur für das System, auf dem es läuft. Für beide Systeme führt man es auf beiden aus.

```bash
desktop/build.sh
```

Das Skript baut die Oberfläche, bündelt den Server und baut die App. Ergebnis unter macOS:
`desktop/src-tauri/target/release/bundle/macos/Procurator Capsularum.app`. Mit `BUNDLES=app,dmg` entsteht
zusätzlich ein Installationsabbild (ungetestet). Die App ist **nicht signiert und nicht beglaubigt**. Eine selbst
gebaute App öffnet sich normal. Eine heruntergeladene blockiert macOS zuerst (Rechtsklick, «Öffnen»).

### Linux

Unter Linux entsteht ein `.deb` in `desktop/src-tauri/target/release/bundle/deb/`. Gibt es `makepkg` (Arch),
verpackt das Skript denselben Inhalt zusätzlich als Arch-Paket (`linux/PKGBUILD`) und nennt am Ende den
Befehl zum Installieren:

```bash
sudo pacman -U desktop/build/pkg/procurator-capsularum-*.pkg.tar.zst
```

Danach steht die App im App-Launcher. Entfernen: `sudo pacman -R procurator-capsularum`.

Unter NVIDIA mit Wayland setzt die Hülle `__NV_DISABLE_EXPLICIT_SYNC=1`, sonst bricht das Fenster mit
`Error 71 (Protokollfehler)` ab.

### macOS

**Virenscanner:** Manche Echtzeitschutz-Programme blockieren die frisch übersetzten Build-Skripte von Cargo. Typisch
ist `Failed to clean up … Operation not permitted (os error 1)` bei `proc-macro2`. Hilft eine Ausnahme nicht, baut
man mit einem Zielordner ausserhalb des Home-Ordners, zum Beispiel
`CARGO_TARGET_DIR=/private/tmp/pc-target desktop/build.sh`. Die App liegt dann unter diesem Ordner.
Ein Programm mit Verhaltensüberwachung fragt womöglich auch beim Start der App nach: Der gebündelte Server
(`pc-server`) legt Einstellungen, Verlauf und Index im Ordner der App-Daten ab. Die Freigabe gilt oft nur für genau
diese Programmdatei, nach einem neuen Bau fragt der Schutz erneut.

## Wie es zusammenhängt

1. Die Hülle startet `pc-server` und liest die erste Zeile seiner Ausgabe: `PROCURATOR_READY http://127.0.0.1:PORT`.
2. Das Fenster zeigt zuerst `splash/index.html` und wechselt dann auf diese Adresse. Scheitert der Start, steht der
   Grund im Fenster.
3. Der Server hört an einem freien Port. Schliesst die Hülle (oder stürzt sie ab), endet der Standardeingang des
   Servers, und er beendet sich selbst.

Den Server allein ohne Hülle starten: `uv run python -m procurator.desktop`. Zum Fehlersuchen zeigt
`PROCURATOR_LOG=info` jede Anfrage. Mit `PROCURATOR_SERVER=/Pfad/zum/pc-server` nimmt die Hülle einen anderen
Server (zum Beispiel bei `npx tauri dev`).

## Lizenzen

Die App steht unter der AGPL-3.0-or-later wie das ganze Programm. Mitgeliefert werden Tauri (MIT oder
Apache-2.0) und PyInstaller (GPL-2.0 mit Ausnahme für gebündelte Programme) sowie die Bausteine des Programms.
Der Dialog «Über das Programm» führt sie auf. `unar` und Ollama werden **nicht** mitgeliefert und bleiben separat
zu installieren.
