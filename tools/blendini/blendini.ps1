# Runs the art workshop (a Docker image with Blender 5.2, Godot 4.7.2 and Python+Pillow) on this repo, from PowerShell.
#
#   tools\blendini\blendini.ps1 versions
#   tools\blendini\blendini.ps1 build art/blender/<asset>
#   tools\blendini\blendini.ps1 py art/pixel/<asset>/src/build.py
#   tools\blendini\blendini.ps1 rebuild-image        (force a fresh build)
#
# The image is built the first time it is needed, and built again by itself whenever the Dockerfile or entry.sh
# changed since (the image carries a label with their fingerprint; Docker's cache makes an entry.sh change quick).
# The repo is mounted at /work, so anything written lands in the checkout you ran this from. Godot's import cache in
# the box is a Docker volume of its own (unbroken-blendini-godot), so the editor's game\.godot is never touched.
# See tools\blendini\setup-windows.md for getting Docker onto a Windows machine.
$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = (Resolve-Path (Join-Path $here "..\..")).Path
$image = if ($env:BLENDINI_IMAGE) { $env:BLENDINI_IMAGE } else { "unbroken/blendini" }
$cache = if ($env:BLENDINI_CACHE) { $env:BLENDINI_CACHE } else { "unbroken-blendini-godot" }

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "blendini: docker is not on PATH. See tools\blendini\setup-windows.md"
    exit 1
}
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "blendini: Docker is installed but not running. Start Docker Desktop (D:\Docker\app\Docker Desktop.exe) and try again."
    exit 1
}

# The fingerprint of what the image is built from; blendini.sh works it out the same way, byte for byte.
$bytes = [IO.File]::ReadAllBytes((Join-Path $here "Dockerfile")) + [IO.File]::ReadAllBytes((Join-Path $here "entry.sh"))
$sha = [Security.Cryptography.SHA1]::Create()
$src = (-join ($sha.ComputeHash([byte[]]$bytes) | ForEach-Object { $_.ToString("x2") })).Substring(0, 12)
# (Read as JSON: PowerShell 5.1 strips the quotes a Go template would need. A missing image is an error on stderr,
# which "Stop" would turn into a crash, so this one call runs under "Continue".)
$ErrorActionPreference = "Continue"
$info = docker image inspect $image 2> $null
$ErrorActionPreference = "Stop"
$built = ""
if ($LASTEXITCODE -eq 0) {
    $labels = ($info | Out-String | ConvertFrom-Json)[0].Config.Labels
    if ($labels -and $labels."blendini.src") { $built = $labels."blendini.src" }
}

$rebuild = ($args.Count -gt 0) -and ($args[0] -eq "rebuild-image")
if ($rebuild -or ($built -ne $src)) {
    if ($built -and -not $rebuild) { Write-Host "blendini: the Dockerfile or entry.sh changed, so the image is built again" }
    Write-Host "» docker build --label blendini.src=$src -t $image $here"
    docker build --label "blendini.src=$src" -t $image $here
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if ($rebuild) { exit 0 }
}

# The box's own Godot cache: made once, and handed to the box's user (a new volume belongs to root).
$ErrorActionPreference = "Continue"
docker volume inspect $cache *> $null
$haveCache = ($LASTEXITCODE -eq 0)
$ErrorActionPreference = "Stop"
if (-not $haveCache) {
    Write-Host "» docker volume create $cache"
    docker volume create $cache | Out-Null
    docker run --rm --user root --entrypoint chown -v "${cache}:/cache" $image 1000:1000 /cache
}

$tty = @()
if (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) { $tty = @("-it") }

Write-Host "» docker run --rm $($tty -join ' ') -v ${repo}:/work -v ${cache}:/work/game/.godot $image $($args -join ' ')"
& docker run --rm @tty -v "${repo}:/work" -v "${cache}:/work/game/.godot" $image @args
exit $LASTEXITCODE
