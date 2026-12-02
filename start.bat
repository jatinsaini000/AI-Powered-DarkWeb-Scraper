@echo off
cd /d "%~dp0"
echo === Starting AI powered Dark Web Scraper ===

:: 1. Start Docker Desktop if not already running
docker info >nul 2>&1
if errorlevel 1 (
    echo Starting Docker Desktop...
    start "" "C:\Program Files\Docker\Docker\Docker Desktop.exe"
    :wait_docker
    timeout /t 3 /nobreak >nul
    docker info >nul 2>&1
    if errorlevel 1 goto wait_docker
)
echo Docker is ready.

:: 2. Restart container cleanly
docker stop robin-app >nul 2>&1
if not exist "investigations" mkdir "investigations"

echo Starting container (Tor + Streamlit)...
docker run -d --rm --name robin-app ^
  -v "%cd%\.env:/app/.env" ^
  -v "%cd%\ui.py:/app/ui.py" ^
  -v "%cd%\llm_utils.py:/app/llm_utils.py" ^
  -v "%cd%\llm.py:/app/llm.py" ^
  -v "%cd%\search.py:/app/search.py" ^
  -v "%cd%\scrape.py:/app/scrape.py" ^
  -v "%cd%\investigations:/app/investigations" ^
  --add-host=host.docker.internal:host-gateway ^
  -p 8501:8501 ^
  robin >nul

:: 3. Wait for Streamlit (after Tor finishes bootstrapping)
echo Waiting for Tor and Web UI at http://localhost:8501 ...
:wait_ui
timeout /t 3 /nobreak >nul
powershell -NoProfile -Command "try { if ((Invoke-WebRequest -Uri http://localhost:8501 -UseBasicParsing -TimeoutSec 2).StatusCode -eq 200) { exit 0 } else { exit 1 } } catch { exit 1 }"
if errorlevel 1 goto wait_ui

:: 4. Open browser automatically
echo App is live! Opening http://localhost:8501 ...
start http://localhost:8501
