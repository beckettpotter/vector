# Vector carrier PCB (Rev A): hardware files

The KiCad project for the tracker carrier board is in `vector-carrier-revA.7z`. It holds `vector.kicad_sch` (schematic),
`vector.kicad_pcb` (board layout) and `vector.kicad_pro` (project file).

The archive is **password protected** (AES-256, and the file names are encrypted too). The password is not in this
repository. Beckett keeps it.

Important: this repository is public, so the archive is public too. The password stops people reading the files, but
anyone can download the encrypted file and try to guess the password offline. A long random password makes that
impractical. If the files should be truly private, use a separate private repository instead.

## Open it (Fedora)

    sudo dnf install p7zip p7zip-plugins
    7z x hardware/vector-carrier-revA.7z

It asks for the password and creates a `Vector/` folder. Open `Vector/vector.kicad_pro` in KiCad.

On Windows or Mac, 7-Zip or Keka opens it the same way.

## Update it after changing the board

Do not add the plain KiCad files to git. Re-make the archive from the `Vector/` folder:

    7z a -t7z -mhe=on -p hardware/vector-carrier-revA.7z Vector/vector.kicad_pro Vector/vector.kicad_sch Vector/vector.kicad_pcb

(`-p` asks for the password; `-mhe=on` hides the file names.) Then commit only the `.7z`.

Part and pin decisions for the board are in `docs/HARDWARE_DECISIONS.md`.
