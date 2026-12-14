# wsnotes

Minimal terminal workspace notes and task scratchpad for Windows, Linux, and macOS. Stores notes locally in a compact single-folder layout with instant keyboard navigation and live search.

```
 Workspace Notes
+---- Notes -------+------------------ Content -------------------+
| > [ ] Lab Report | section 3 draft, due Friday                  |
|   [x] Reading    | chapter 4 summary complete                   |
|   Checklist      | prepare slides for review                    |
+------------------+----------------------------------------------+
 [Up/Down] select  [n] new  [e] edit  [Space] task  [d] delete  [/] search  [q] quit
```

## Install

### Windows (PowerShell)

```powershell
irm https://raw.githubusercontent.com/0xAre/wsnotes/main/install.ps1 | iex
```

Installs to `%LOCALAPPDATA%\Programs\wsnotes\wsnotes.exe` and adds it to your User `PATH` without administrator privileges.

### Linux (x86_64) & macOS (Apple Silicon)

```sh
curl -fsSL https://raw.githubusercontent.com/0xAre/wsnotes/main/install.sh | sh
```

Installs to `~/.local/bin/wsnotes`. Ensure `~/.local/bin` is in your `PATH`.

### Verify Release Checksums

Every release publishes a `SHA256SUMS` file alongside the prebuilt binaries. Both installer scripts automatically verify the SHA-256 checksum before replacing the binary.

## Usage

Run `wsnotes` from any terminal window:

```sh
wsnotes
wsnotes --store /path/to/custom/store.dat
wsnotes --help
```

### Keyboard Controls

| Key | Action |
| :--- | :--- |
| `Up` / `Down` | Move note selection |
| `n` | Create a new note (enter title, `Enter`, enter body, `Enter`) |
| `e` | Edit the selected note body |
| `Space` | Toggle `[ ]` / `[x]` task status on the selected note |
| `d` then `y` | Delete the selected note |
| `/` | Filter notes by title or content (`Enter` apply, `Esc` clear) |
| `q` or `Esc` | Exit |

## Data Location

Notes are stored locally in your standard OS user data directory:

- Windows: `%LOCALAPPDATA%\wsnotes\`
- Linux / macOS: `${XDG_DATA_HOME:-~/.local/share}/wsnotes/`

## License

MIT. See [LICENSE](LICENSE).
