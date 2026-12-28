@echo off
where git >nul 2>nul || (echo Git is not installed. See README.md, step 1. & exit /b 1)
(cd /d "%~dp0" && git -c "alias.day=!sh ./tools/day.sh" day %* && exit /b 0) || exit /b 1
