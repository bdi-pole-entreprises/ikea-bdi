@echo off
rem Starts the local server of the BDI IKEA website and opens the browser.
rem It serves the deploy\ folder, which is the ONLY copy of the site and the same
rem one that is dragged to Netlify: what you test here is exactly what gets published.
rem Leave this window open while you work; closing it stops the server.
rem It first checks catalog.json and stops here to show the error if it has one.
python "%~dp0check_catalog.py" || pause
cd /d "%~dp0deploy"
echo Local server at http://localhost:8791/  (close this window to stop it)
start "" http://localhost:8791/
python -m http.server 8791
