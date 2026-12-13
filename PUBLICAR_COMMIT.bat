@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || goto :fail
where git >nul 2>&1 || goto :fail
if not exist .git goto :fail
git remote set-url origin https://github.com/SrTristeSad/Dead-Harvest-2.git || goto :fail
for /f "delims=" %%S in ('git status --porcelain') do goto :fail
git log -1 --oneline main || goto :fail
echo Enviando o commit existente, sem recriar o historico.
git push --atomic -u origin refs/heads/main:refs/heads/main --tags || goto :fail
git fetch origin main || goto :fail
set "LOCAL_HEAD="
set "REMOTE_HEAD="
for /f "delims=" %%H in ('git rev-parse main') do set "LOCAL_HEAD=%%H"
for /f "delims=" %%H in ('git rev-parse origin/main') do set "REMOTE_HEAD=%%H"
if not "%LOCAL_HEAD%"=="%REMOTE_HEAD%" goto :fail
echo Publicado e conferido: %LOCAL_HEAD%
pause
exit /b 0
:fail
echo Publicacao nao concluida. Nenhum push forcado foi usado.
pause
exit /b 1
