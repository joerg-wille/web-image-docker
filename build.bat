@echo off
REM Usage: build.bat [-clean] [-purge] [<JavaFile.java>]
setlocal EnableDelayedExpansion

set "SCRIPT_DIR=%~dp0"
if "!SCRIPT_DIR:~-1!"=="\" set "SCRIPT_DIR=!SCRIPT_DIR:~0,-1!"
set "DIST_DIR=!SCRIPT_DIR!\dist"
set "DO_CLEAN=false"
set "DO_PURGE=false"
set "JAVA_FILE="

REM ── Parse arguments ──────────────────────────────────────────────────────────
:parse_args
if "%~1"=="" goto args_done
if /i "%~1"=="-clean" (
    set "DO_CLEAN=true"
    shift
    goto parse_args
)
if /i "%~1"=="-purge" (
    set "DO_PURGE=true"
    shift
    goto parse_args
)
set "JAVA_FILE=%~1"
shift
goto parse_args
:args_done

if "!DO_CLEAN!"=="false" if "!DO_PURGE!"=="false" if "!JAVA_FILE!"=="" (
    echo Usage: build.bat [-clean] [-purge] [^<JavaFile.java^>]
    exit /b 1
)

REM ── Clean (no Docker needed) ─────────────────────────────────────────────────
if "!DO_CLEAN!"=="true" (
    if not "!JAVA_FILE!"=="" (
        for %%F in ("!JAVA_FILE!") do set "BASE=%%~nF"
        set "TARGET=!DIST_DIR!\!BASE!"
        if exist "!TARGET!\" (
            echo Removing !TARGET! ...
            rmdir /s /q "!TARGET!"
        ) else (
            echo Nothing to clean: !TARGET! does not exist.
        )
    ) else (
        if exist "!DIST_DIR!\" (
            echo Removing !DIST_DIR! ...
            rmdir /s /q "!DIST_DIR!"
        ) else (
            echo Nothing to clean: dist\ does not exist.
        )
    )
)

REM ── Purge Docker image ───────────────────────────────────────────────────────
if "!DO_PURGE!"=="true" (
    where docker >nul 2>&1
    if %errorlevel% neq 0 (
        echo Docker is not installed - nothing to purge.
    ) else (
        echo Removing Docker image 'web-image' ...
        docker rmi web-image 2>nul && echo Done. || echo Image 'web-image' not found or Docker is not running.
    )
)

if "!JAVA_FILE!"=="" exit /b 0

REM ── 1. Docker installed? ────────────────────────────────────────────────────
where docker >nul 2>&1
if %errorlevel% neq 0 (
    echo Error: Docker is not installed.
    echo        Please install Docker Desktop: https://www.docker.com/products/docker-desktop/
    exit /b 1
)

REM ── 2. Docker daemon running? (start Docker Desktop automatically) ──────────
docker info >nul 2>&1
if %errorlevel% neq 0 (
    echo Docker is not running. Starting Docker Desktop ...
    set "DD=%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
    if exist "%DD%" (
        start "" "%DD%"
    ) else (
        echo Error: Docker Desktop not found.
        echo        Please start Docker Desktop manually and try again.
        exit /b 1
    )
    echo Waiting for Docker
    set /a _count=0
    :wait_loop
        timeout /t 2 /nobreak >nul
        set /a _count+=1
        docker info >nul 2>&1
        if %errorlevel% equ 0 goto docker_ready
        if %_count% lss 30 goto wait_loop
    echo Error: Docker is not ready after 60 seconds.
    echo        Please start Docker Desktop manually and try again.
    exit /b 1
    :docker_ready
    echo Docker is ready.
)

REM ── 3. Build image if not present ───────────────────────────────────────────
docker image inspect web-image >nul 2>&1
if %errorlevel% neq 0 (
    echo Image 'web-image' not found - building ...
    docker build -t web-image "!SCRIPT_DIR!\docker"
)

REM ── 4. Resolve Java file path relative to repo root ─────────────────────────
for %%F in ("!JAVA_FILE!") do set "ABS_JAVA=%%~fF"
set "STRIP=!SCRIPT_DIR!\"
call set "REL_JAVA=%%ABS_JAVA:!STRIP!=%%"
set "REL_JAVA=!REL_JAVA:\=/!"

REM ── 5. Run container ────────────────────────────────────────────────────────
docker rm -f web-image 2>nul
docker run --rm --name web-image -v "!SCRIPT_DIR!:/work" -p 8000:8000 web-image "!REL_JAVA!"
