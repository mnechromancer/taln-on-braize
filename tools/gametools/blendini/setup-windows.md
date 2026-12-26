# Setting up Blendini's workshop on Windows

Blendini runs Blender and Godot inside a **Docker container**: a throwaway Linux box holding Blender 5.2.3, Godot,
Python with Pillow and numpy, git-lfs and a virtual screen. Only the mounted repo folder keeps what it writes. One Docker
Desktop install and one image per Godot version (`gametools/blendini`) serve every repo that uses gametools.

Needs: Windows 10 22H2 (build 19045) or newer, virtualization on in the BIOS, about 6 GB of disk.

## 1. WSL 2

In an **Administrator** PowerShell:

```powershell
wsl --install --no-distribution
```

```powershell
wsl --update
```

Reboot, then check `wsl --status` shows `Default Version: 2`.

## 2. Limit WSL's memory

Create `C:\Users\<you>\.wslconfig`:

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

On a smaller PC use about a third of the RAM. Then run `wsl --shutdown` so the next start reads it.

## 3. Docker Desktop on D:

Download Docker Desktop for Windows from https://www.docker.com/products/docker-desktop/ and install it from an
**Administrator** PowerShell in the download folder, so the program and its images stay off C:

```powershell
Start-Process '.\Docker Desktop Installer.exe' -Wait -ArgumentList 'install','--accept-license','--backend=wsl-2','--installation-dir=D:\Docker\app','--wsl-default-data-root=D:\Docker\wsl'
```

In Docker Desktop's Settings: General → "Use the WSL 2 based engine" on, usage statistics off; Resources → Advanced →
disk image location `D:\Docker\wsl`. Apply and restart. Check with `docker run --rm hello-world`.

`docker` works only while Docker Desktop is running (tray icon).

## 4. Build the box

From the repo root:

```powershell
tools\gametools\blendini\blendini.ps1 versions
```

or in Git Bash `tools/gametools/blendini/blendini.sh versions`. The first run downloads Blender (~400 MB) and Godot (~60 MB),
checks their checksums and builds the image (a few minutes). Later runs start in a second or two. The first Godot run
in each project imports it into that project's `.godot/` cache (or into the box's own Docker volume, in a repo whose
`gametools.toml` sets `godot_cache = "volume"`).

## If it goes wrong

| It says | Do |
|---|---|
| `The WSL 2 kernel file is not found` | `wsl --update` as Administrator, reboot |
| `Please enable the Virtual Machine Platform Windows feature` | `dism /online /enable-feature /featurename:VirtualMachinePlatform /all /norestart` as Administrator, reboot |
| "Virtualization support not detected" | Turn on SVM / VT-x in the BIOS |
| `docker: error during connect` / "not running" | Start Docker Desktop |
| Files written by the box can't be deleted | Nothing in the box runs as root, so this shouldn't happen; if it does: `docker run --rm -v <repo>:/work --user root gametools/blendini shell`, then `chown -R 1000 /work/<path>` |
| `shot` pictures come out black | Mesa's software Vulkan is missing; check the Dockerfile's `mesa-vulkan-drivers` line, then `blendini rebuild-image` |

## What is not in the box

SSH keys, Claude login, any secrets. The box sees the repo folder and nothing else.
