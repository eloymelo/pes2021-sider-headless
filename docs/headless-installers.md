# Run Windows installers and tools on a headless host

Use this guide when your mod ships with a graphical Windows installer, or to
run other Windows tools against the game's prefix: editors, save tools and
similar. Run **host** commands as your normal Linux user; **client** means
your computer. These examples use X display `:99` and VNC port `5902`.
Choose unused numbers if either is occupied.

## 1. Locate the game and Proton (host)

Find the Steam client from the link Steam keeps in your home folder, then set
the game path to your Steam library:

```bash
steam_client=$(readlink -f "$HOME/.steam/steam")
game_dir='/path/to/steam-library/steamapps/common/eFootball PES 2021'
proton="$steam_client/steamapps/common/Proton - Experimental/proton"
steamapps_dir=$(dirname -- "$(dirname -- "$game_dir")")
compat_data="$steamapps_dir/compatdata/1259970"

printf '%s\n' "$steam_client"
test -f "$game_dir/PES2021.exe"
test -d "$compat_data/pfx"
test -x "$proton"
```

Common Steam locations are `~/.local/share/Steam` and, on Debian's
`steam-installer`, `~/.steam/debian-installation`. If a check fails, find
your actual paths before continuing. Proton Experimental runs installers
well; it needs to be installed in Steam (Library → Tools). Make a backup and
check free space before installing a mod.

## 2. Start a temporary display (host)

Install `Xvfb`, `openbox`, and `x11vnc`. On Debian based systems:

```bash
sudo apt update
sudo apt install xvfb openbox x11vnc
```

Create a separate VNC password. Do not reuse an SSH or sudo password.
Traditional VNC password authentication has an eight character limit; keep
the VNC service bound to loopback and connect through SSH.

```bash
mkdir -p "$HOME/.vnc"
chmod 700 "$HOME/.vnc"
x11vnc -storepasswd
chmod 600 "$HOME/.vnc/passwd"
```

In a terminal you can keep open:

```bash
Xvfb :99 -screen 0 1920x1080x24 -nolisten tcp \
  > /tmp/pes-install-xvfb.log 2>&1 &
xvfb_pid=$!

DISPLAY=:99 openbox > /tmp/pes-install-openbox.log 2>&1 &
openbox_pid=$!

x11vnc -display :99 -localhost -rfbport 5902 -forever -shared \
  -rfbauth "$HOME/.vnc/passwd" > /tmp/pes-install-vnc.log 2>&1 &
vnc_pid=$!

printf 'Xvfb=%s Openbox=%s x11vnc=%s\n' \
  "$xvfb_pid" "$openbox_pid" "$vnc_pid"
```

Record the PIDs. A blank desktop is normal until an installer opens. The
VNC listener is local to the host, so no router or firewall port is needed.
Messages such as `extension "DPMS" missing` or openbox's missing menu file
are harmless.

Background jobs belong to this terminal: closing it stops the display and
any installer running on it. Keep it open until you are done, or use `tmux`.

## 3. Connect the viewer (client)

Replace `<user>` and `<host>` with your SSH login and server address:

```bash
ssh -N -L 5902:127.0.0.1:5902 <user>@<host>
```

Leave the tunnel running. Point a VNC viewer to `127.0.0.1:5902` and use
the VNC password created above. On macOS, you can open Screen Sharing with:

```bash
open 'vnc://127.0.0.1:5902'
```

When you run host commands from the client over SSH, quote them: the
client's shell otherwise expands `~` to **its own** home before SSH sends the
command (`ssh <user>@<host> 'cat ~/file'`).

## 4. Run the installers under Proton (host)

**Quit the game first.** With PES running, a program started in the same
prefix joins the game's Wine session, which draws on the game's display. On
the temporary display it then fails with an error such as
`X Error of failed request: BadWindow`. Check:

```bash
pgrep -a PES2021 || echo 'PES is closed'
```

In another host terminal, set the variables from step 1 again if necessary.
Then set the display and the game's existing Steam paths:

```bash
export DISPLAY=:99
export STEAM_COMPAT_DATA_PATH="$compat_data"
export STEAM_COMPAT_CLIENT_INSTALL_PATH="$steam_client"
export PROTON_USE_XALIA=0

installer='/path/to/mod/installer.exe'
cd -- "$(dirname -- "$installer")"
"$proton" run "./$(basename -- "$installer")"; echo "== done $?"
```

Replace `installer` with the actual executable, and type its exact name: a
placeholder runs nothing. Run each part in the order given by the mod author
and wait for `== done` before the next. Keep multipart installer files
together in their original directory, and start a multipart set with its
first part (often `part001.exe` or `part1.exe`, not a small launcher of a
similar name).

`PROTON_USE_XALIA=0` turns off Proton's accessibility helper. Without it, a
harmless "This application could not be started" box may appear; click No.

An installer may target the **game directory** or a **save directory inside
the Proton prefix**. Inspect the existing save tree under
`"$compat_data/pfx/drive_c/users"`; do not guess a save destination. Proton
usually exposes Linux paths to Windows programs under `Z:\\`, so the game
folder is reachable as `Z:\path\to\steam-library\steamapps\common\eFootball PES 2021`.
Save installers usually default to the right place:
`C:\users\steamuser\Documents\KONAMI\eFootball PES 2021\save`.

Read any installer errors. A file sharing violation can mean another process
has the file open. Close installers and mod launchers before testing the game.

## 5. Other Windows tools (editors, save tools)

Editors and save tools run the same way: same display, same variables, game
closed. Back up the save folder first:

```bash
cp -a "$compat_data/pfx/drive_c/users/steamuser/Documents/KONAMI" \
  "$HOME/pes2021-KONAMI-backup-$(date +%Y%m%d-%H%M%S)"

tool='/path/to/tool/Tool.exe'
cd -- "$(dirname -- "$tool")"
"$proton" run "./$(basename -- "$tool")"; echo "== closed $?"
```

In the tool's file dialogs, open the save from
`C:\users\steamuser\Documents\KONAMI\eFootball PES 2021\save` and the game
folder through `Z:\`. Tools built on .NET usually run on Proton's built-in
Wine Mono; if one reports a missing .NET Framework, install it into the
prefix with `protontricks`. Tools that bundle their own Visual C++ runtime
DLLs next to the `.exe` need nothing extra.

## 6. Close the temporary display

Close the installer and viewer. Stop the client SSH tunnel with Ctrl+C. In
the original host terminal, stop only the PIDs you recorded:

```bash
kill -TERM "$vnc_pid" "$openbox_pid" "$xvfb_pid"
```

If that shell is gone, identify the exact `:99` and VNC processes first:

```bash
ps -eo pid,comm,args |
  awk '$2=="Xvfb" || $2=="x11vnc" || $2=="openbox" {print}'
ss -ltnp | grep -E ':5902([[:space:]]|$)' || true
```

Other X displays may belong to Steam or unrelated services. Leave the
game's Proton prefix intact; it may contain saves and settings.
