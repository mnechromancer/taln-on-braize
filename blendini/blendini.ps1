# Runs Blendini's workshop (a Docker image with Blender 5.2 and Godot) on the repo this folder sits in, from
# PowerShell. Same behaviour as blendini.sh beside it: see that file's header for the gametools.toml keys.
#
#   <here>\blendini.ps1 versions
#   <here>\blendini.ps1 help
#   <here>\blendini.ps1 rebuild-image        (force a fresh build)
#
# This file is saved as UTF-8 with a byte-order mark so Windows PowerShell 5.1 reads the » character correctly.
$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path

# The repo is the nearest folder above this one that holds a gametools.toml, else three folders up
# (<repo>\tools\gametools\blendini).
$repo = $null
$d = $here
while ($d) {
    if (Test-Path (Join-Path $d "gametools.toml")) { $repo = $d; break }
    $parent = Split-Path -Parent $d
    if ($parent -eq $d) { break }
    $d = $parent
}
if (-not $repo) { $repo = (Resolve-Path (Join-Path $here "..\..\..")).Path }
if (-not $here.StartsWith($repo, [StringComparison]::OrdinalIgnoreCase)) {
    Write-Host "blendini: $here is not inside the repo $repo"
    exit 1
}
$rel = $here.Substring($repo.Length).TrimStart('\', '/').Replace('\', '/')
$confPath = Join-Path $repo "gametools.toml"

# One scalar from gametools.toml: Get-Conf <section> <key> [default].
function Get-Conf([string]$section, [string]$key, [string]$default = "") {
    if (-not (Test-Path $confPath)) { return $default }
    $cur = ""
    foreach ($line in [IO.File]::ReadAllLines($confPath)) {
        if ($line -match '^\s*\[') { $cur = ($line -replace '\s', ''); continue }
        if ($cur -eq "[$section]" -and $line -match ('^\s*' + [regex]::Escape($key) + '\s*=\s*(.*?)\s*(#.*)?$')) {
            $v = $Matches[1].Trim('"')
            if ($v) { return $v } else { return $default }
        }
    }
    return $default
}

$versionsPath = Join-Path $here "godot-versions.txt"
$firstVersion = ([IO.File]::ReadAllLines($versionsPath) | Where-Object { $_ -and -not $_.StartsWith("#") } | Select-Object -First 1).Split(" ")[0]
$godotWanted = Get-Conf "godot" "version" $firstVersion
$templates = Get-Conf "godot" "export_templates"
$tag = "gametools/blendini:godot-$godotWanted"
if ($templates) { $tag += "-$templates" }
$image = if ($env:BLENDINI_IMAGE) { $env:BLENDINI_IMAGE } else { Get-Conf "blendini" "image" $tag }
$project = (Get-Conf "blendini" "project").TrimEnd('/')
$cacheMode = Get-Conf "blendini" "godot_cache" "shared"
$cache = if ($env:BLENDINI_CACHE) { $env:BLENDINI_CACHE } else { Get-Conf "blendini" "cache_volume" ("gametools-godot-" + (Split-Path -Leaf $repo)) }
$dockerHint = Get-Conf "blendini" "docker_desktop"

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "blendini: docker is not on PATH. See $rel/setup-windows.md"
    exit 1
}
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    $hint = if ($dockerHint) { " ($dockerHint)" } else { "" }
    Write-Host "blendini: Docker is installed but not running. Start Docker Desktop$hint and try again."
    exit 1
}

# Fingerprint of what the image is built from; blendini.sh computes the same bytes.
$bytes = [IO.File]::ReadAllBytes((Join-Path $here "Dockerfile")) + [IO.File]::ReadAllBytes((Join-Path $here "entry.sh")) + [IO.File]::ReadAllBytes($versionsPath) + [Text.Encoding]::UTF8.GetBytes("$godotWanted $templates")
$sha = [Security.Cryptography.SHA1]::Create()
$src = (-join ($sha.ComputeHash([byte[]]$bytes) | ForEach-Object { $_.ToString("x2") })).Substring(0, 12)
# Read as JSON: PowerShell 5.1 strips the quotes a Go template needs. A missing image errors on stderr, which "Stop"
# would turn into a crash, so this one call runs under "Continue".
$ErrorActionPreference = "Continue"
$info = docker image inspect $image 2> $null
$inspected = $LASTEXITCODE
$ErrorActionPreference = "Stop"
$built = ""
if ($inspected -eq 0) {
    $labels = ($info | Out-String | ConvertFrom-Json)[0].Config.Labels
    if ($labels -and $labels."blendini.src") { $built = $labels."blendini.src" }
}

$rebuild = ($args.Count -gt 0) -and ($args[0] -eq "rebuild-image")
if ($rebuild -or ($built -ne $src)) {
    if ($built -and -not $rebuild) { Write-Host "blendini: the workshop's files changed; rebuilding the image" }
    $buildArgs = @("--build-arg", "GODOT_VERSION=$godotWanted", "--build-arg", "GODOT_TEMPLATES=$templates")
    if ($env:BLENDER_BASE) { $buildArgs += @("--build-arg", "BLENDER_BASE=$($env:BLENDER_BASE)") }
    Write-Host "» docker build --label blendini.src=$src $($buildArgs -join ' ') -t $image $here"
    docker build --label "blendini.src=$src" @buildArgs -t $image $here
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    if ($rebuild) { exit 0 }
}

# The box's own Godot cache, when asked for: made once, and handed to the box's user (a new volume belongs to root).
$vol = @()
if ($cacheMode -eq "volume") {
    if (-not $project) {
        Write-Host 'blendini: godot_cache = "volume" needs [blendini] project in gametools.toml'
        exit 1
    }
    $ErrorActionPreference = "Continue"
    docker volume inspect $cache *> $null
    $haveVolume = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = "Stop"
    if (-not $haveVolume) {
        Write-Host "» docker volume create $cache"
        docker volume create $cache | Out-Null
        docker run --rm --user root --entrypoint chown -v "${cache}:/cache" $image 1000:1000 /cache
    }
    $vol = @("-v", "${cache}:/work/$project/.godot")
}

$tty = @()
if (-not [Console]::IsInputRedirected -and -not [Console]::IsOutputRedirected) { $tty = @("-it") }

# BLENDINI_CPUS caps the box's cores (the MCP server sets it, so background work leaves the desktop usable).
if ($env:BLENDINI_CPUS) { $tty += @("--cpus", $env:BLENDINI_CPUS) }

Write-Host "» docker run --rm $($tty -join ' ') -e BLENDINI_DIR=$rel -v ${repo}:/work $($vol -join ' ') $image $($args -join ' ')"
& docker run --rm @tty -e "BLENDINI_DIR=$rel" -v "${repo}:/work" @vol $image @args
exit $LASTEXITCODE
