# Add ReShade to PES 2021 under Proton

Optional. This adds ReShade's post-processing (presets, sharpening, colour)
to a Sider setup that already works. ReShade loads as `dxgi.dll` from the
game folder, so Wine must be told to prefer that file over its own.

Set up and test [Sider through Steam](sider-steam.md) first.

## 1. Install ReShade into the game folder (host)

This uses [`reshade-linux.sh`](https://github.com/kevinlekiller/reshade-steam-proton)
by kevinlekiller. It downloads ReShade and its shaders into
`~/.local/share/reshade` and links them into the game folder. It needs `7z`,
`git` and `curl`; on Debian based systems:

```bash
command -v 7z git curl || sudo apt install 7zip git curl
```

Download the script from its repository, read it, then run it:

```bash
chmod +x reshade-linux.sh
./reshade-linux.sh
```

Answer its prompts:

| Prompt | Answer |
| --- | --- |
| Install or uninstall | `i` |
| Game path | the real path of the game folder, for example `/path/to/steam-library/steamapps/common/eFootball PES 2021` |
| Is the path correct | `y` |
| Further confirmations | `y` |

Give the real path, not a symlink to it. Ignore the script's advice about
Steam launch options; step 3 replaces it.

## 2. Check the result (host)

```bash
game_dir='/path/to/steam-library/steamapps/common/eFootball PES 2021'
ls -l "$game_dir/dxgi.dll" "$game_dir/d3dcompiler_47.dll"
grep SearchPaths "$HOME/.local/share/reshade/ReShade.ini"
```

Both DLLs must be symlinks into `~/.local/share/reshade`. Both search paths
must end in `\**` so ReShade finds shaders in subfolders.

If you already have a preset (`*.ini`), copy it into the game folder now.

## 3. Use the ReShade wrapper in Steam

This repository's `start-pes-reshade.sh` sets the DLL overrides and then
hands off to `start-pes-via-sider.sh`. Install both side by side:

```bash
mkdir -p "$HOME/scripts"
install -m 0755 start-pes-via-sider.sh start-pes-reshade.sh "$HOME/scripts/"
bash -n "$HOME/scripts/start-pes-reshade.sh"
printf '%s\n' "$HOME/scripts/start-pes-reshade.sh"
```

In **eFootball PES 2021 → Properties → General → Launch Options**, use the
printed path instead of the Sider wrapper's:

```text
"/absolute/path/to/start-pes-reshade.sh" %command%
```

The wrapper sets `WINEDLLOVERRIDES="d3dcompiler_47=n;dxgi=n,b"` and keeps
any overrides you already pass. `dxgi=n,b` loads ReShade's `dxgi.dll` and
falls back to Proton's own if the file is missing.

## 4. Use it in game

Press **Home** to open ReShade's overlay (on a Mac keyboard through a
streaming client, that's **fn + ←**). Pick or create a preset there.

## Remove ReShade

Switch Launch Options back to the Sider wrapper, then run `reshade-linux.sh`
again, choose its uninstall option and give the same game path. It removes
the links from the game folder.
