# Usage: .\build.ps1 [-clean] [-purge] [<JavaFile.java>]
param(
    [switch]$clean,
    [switch]$purge,
    [string]$JavaFile = ""
)

$scriptDir = $PSScriptRoot
$distDir   = Join-Path $scriptDir "dist"

if (-not $clean -and -not $purge -and $JavaFile -eq "") {
    Write-Host "Usage: .\build.ps1 [-clean] [-purge] [<JavaFile.java>]"
    exit 1
}

# ── Clean (no Docker needed) ──────────────────────────────────────────────────
if ($clean) {
    if ($JavaFile -ne "") {
        $className = [System.IO.Path]::GetFileNameWithoutExtension($JavaFile)
        $target    = Join-Path $distDir $className
        if (Test-Path $target) {
            Write-Host "Removing $target ..."
            Remove-Item -Recurse -Force $target
        } else {
            Write-Host "Nothing to clean: $target does not exist."
        }
    } else {
        if (Test-Path $distDir) {
            Write-Host "Removing $distDir ..."
            Remove-Item -Recurse -Force $distDir
        } else {
            Write-Host "Nothing to clean: dist\ does not exist."
        }
    }
}

# ── Purge Docker image ────────────────────────────────────────────────────────
if ($purge) {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
        Write-Host "Docker is not installed - nothing to purge."
    } else {
        Write-Host "Removing Docker image 'web-image' ..."
        $null = docker rmi web-image 2>&1
        if ($LASTEXITCODE -eq 0) { Write-Host "Done." }
        else { Write-Host "Image 'web-image' not found or Docker is not running." }
    }
}

if ($JavaFile -eq "") { exit 0 }

# ── 1. Docker installed? ──────────────────────────────────────────────────────
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    Write-Host "Error: Docker is not installed." -ForegroundColor Red
    Write-Host "       Please install Docker Desktop: https://www.docker.com/products/docker-desktop/"
    exit 1
}

# ── 2. Docker daemon running? (start Docker Desktop automatically) ────────────
$null = docker info 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Docker is not running. Starting Docker Desktop ..."
    $dd = "$env:ProgramFiles\Docker\Docker\Docker Desktop.exe"
    if (Test-Path $dd) {
        Start-Process $dd
    } else {
        Write-Host "Error: Docker Desktop not found." -ForegroundColor Red
        Write-Host "       Please start Docker Desktop manually and try again."
        exit 1
    }
    Write-Host -NoNewline "Waiting for Docker"
    $elapsed = 0
    do {
        Start-Sleep -Seconds 2
        $elapsed += 2
        $null = docker info 2>&1
        Write-Host -NoNewline "."
    } while ($LASTEXITCODE -ne 0 -and $elapsed -lt 60)
    if ($LASTEXITCODE -ne 0) {
        Write-Host ""
        Write-Host "Error: Docker is not ready after 60 seconds." -ForegroundColor Red
        Write-Host "       Please start Docker Desktop manually and try again."
        exit 1
    }
    Write-Host " ready."
}

# ── 3. Build image if not present ─────────────────────────────────────────────
$null = docker image inspect web-image 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Image 'web-image' not found - building ..."
    docker build -t web-image (Join-Path $scriptDir "docker")
}

# ── 4. Resolve Java file path relative to repo root ───────────────────────────
$absJava = (Resolve-Path $JavaFile).Path
$relJava = [System.IO.Path]::GetRelativePath($scriptDir, $absJava) -replace '\\', '/'

# ── 5. Run container ──────────────────────────────────────────────────────────
docker rm -f web-image 2>$null
docker run --rm --name web-image -v "${scriptDir}:/work" -p 8000:8000 web-image $relJava
