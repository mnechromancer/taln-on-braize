# Getting the art workshop onto a Windows machine

Blendini and Pixini do their Blender, Godot and pixel-script work inside a **Docker container**: a small Linux box that
runs on your PC, holds exactly the tools they need (Blender 5.2.3, Godot 4.7.2, Python with Pillow, git-lfs, a virtual
screen) and touches nothing else. The box is thrown away after every command; only the repo folder, mounted inside it,
keeps what it wrote. On Windows that box runs on **WSL 2** (Windows Subsystem for Linux).

**On Jamison's PC this is already done**: Docker Desktop lives at `D:\Docker\app` with its data on `D:\Docker\wsl`, and
`C:\Users\itspe\.wslconfig` caps WSL at 16 GB and 8 threads. Docker doesn't start with Windows, so start
`D:\Docker\app\Docker Desktop.exe` before calling the workshop, then skip to step 4.

What a fresh machine needs: Windows 10 64-bit 22H2 (build 19045) or newer, virtualization on in the BIOS, and about
**6 GB of disk**.

## 1. WSL 2

In PowerShell **as Administrator**:

```powershell
wsl --install --no-distribution
wsl --update
```

Reboot, then `wsl --status` should say `Default Version: 2`.

## 2. Limit what WSL may use

Make `C:\Users\<you>\.wslconfig` (plain text, no extension):

```ini
[wsl2]
memory=16GB
processors=8
swap=4GB
swapFile=D:\Docker\swap.vhdx

[experimental]
autoMemoryReclaim=gradual
sparseVhd=true
```

On a smaller PC use about a third of the RAM. Then `wsl --shutdown` so the next start reads it.

## 3. Docker Desktop, on D:

Download Docker Desktop for Windows from https://www.docker.com/products/docker-desktop/ and, in an **Administrator**
PowerShell in the download folder, install it off C::

```powershell
Start-Process '.\Docker Desktop Installer.exe' -Wait -ArgumentList 'install','--accept-license','--backend=wsl-2','--installation-dir=D:\Docker\app','--wsl-default-data-root=D:\Docker\wsl'
```

In Docker Desktop's Settings: "Use the WSL 2 based engine" ticked, usage statistics off, and Resources → Advanced shows
the disk image on `D:\Docker\wsl`. Check it with `docker run --rm hello-world`.

## 4. Build the box

From the repo root in Git Bash:

```bash
tools/blendini/blendini.sh versions
```

or in PowerShell:

```powershell
tools\blendini\blendini.ps1 versions
```

The first run builds the image (it downloads Blender, about 400 MB, and Godot, about 60 MB, and checks their checksums),
which takes a few minutes. Every later run starts in a second or two. The first Godot run in the box imports the project
into the box's own cache volume, which takes a few minutes more.

## If it goes wrong

| It says | Do |
|---|---|
| `Docker Desktop is unable to start` | Check WSL first: `wsl -d docker-desktop -e true`. If that hangs, `wsl --shutdown` and start Docker Desktop again |
| `WSL 2 requires an update to its kernel component` | `wsl --update` in an Administrator PowerShell, then reboot |
| "Virtualization support not detected" | Switch SVM / Virtualization on in the BIOS (on a Ryzen board: Advanced → CPU → SVM Mode) |
| `docker: error during connect` | Docker Desktop is not running; start it |
| `entry.sh: $'\r': command not found` | `entry.sh` was checked out with Windows line endings; `.gitattributes` pins it to LF, so `git checkout -- tools/blendini/entry.sh` |
| Godot in the box can't find a class | The swarm GDExtension is Windows-only: the box loads models and sprites, never the slice. In-game pictures are taken on the host (CLAUDE.md) |
| The box's Godot cache is stale or broken | `docker volume rm unbroken-blendini-godot`; the next run makes a fresh one |

## What is **not** in the box

Your SSH keys, your Claude login, anything outside the repo. The box sees the repo folder and nothing else, so the worst
a script in there can do is to the checkout, which git can undo.
