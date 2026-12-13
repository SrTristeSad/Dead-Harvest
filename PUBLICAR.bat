@echo off
setlocal EnableExtensions DisableDelayedExpansion
cd /d "%~dp0" || goto :fail
set "SRC=%CD%"
set "REPO=https://github.com/SrTristeSad/Dead-Harvest-2.git"
set "STAGE=%TEMP%\DeadHarvest-publicar-%RANDOM%-%RANDOM%"

echo === Dead Harvest - Publicar no GitHub ===
if not exist "%SRC%\project.godot" (
    echo ERRO: coloque PUBLICAR.bat na pasta de project.godot.
    goto :fail
)
where git >nul 2>&1
if errorlevel 1 (
    echo ERRO: instale Git for Windows: https://git-scm.com/download/win
    goto :fail
)
where robocopy >nul 2>&1
if errorlevel 1 goto :fail
if exist "%STAGE%" goto :fail

echo Repositorio: %REPO%
echo Destino: branch main
echo Baixando historico atual...
git clone --branch main --single-branch "%REPO%" "%STAGE%"
if errorlevel 1 goto :fail

echo Copiando projeto, sem cache, arquivos de ambiente ou arquivos compactados...
robocopy "%SRC%" "%STAGE%" /E /XJ /R:1 /W:1 /XD .git .godot .import .vs .idea __pycache__ /XF *.zip *.tmp *.log .env .env.* *.pem *.key *.pfx *.p12 export_presets.cfg /NFL /NDL /NJH /NJS /NP
if errorlevel 8 goto :fail

git -C "%STAGE%" add -A
if errorlevel 1 goto :fail
git -C "%STAGE%" diff --cached --quiet
if errorlevel 2 goto :fail
if not errorlevel 1 goto :unchanged

echo.
echo Alteracoes a publicar:
git -C "%STAGE%" status --short
if errorlevel 1 goto :fail
git -C "%STAGE%" diff --cached --stat
if errorlevel 1 goto :fail
echo.
echo ATENCAO: o repositorio e publico. Verifique licencas e dados privados.
echo Arquivos existentes no GitHub que nao estao nesta pasta serao preservados.
choice /C SN /N /M "Publicar as alteracoes na main? [S/N] "
if errorlevel 2 goto :cancel
if not errorlevel 1 goto :fail

git -C "%STAGE%" commit -m "Atualiza projeto Dead Harvest"
if errorlevel 1 (
    echo Confira a identidade do Git: git config --global user.name e user.email.
    goto :fail
)
git -C "%STAGE%" push origin main
if errorlevel 1 (
    echo Push recusado ou falhou. Nenhum push forcado foi executado.
    echo Verifique a autenticacao e atualizacoes concorrentes no GitHub.
    goto :fail
)
echo.
echo Projeto publicado com sucesso: https://github.com/SrTristeSad/Dead-Harvest-2
goto :cleanup

:unchanged
echo Nenhuma alteracao nova para publicar.
goto :cleanup

:cancel
echo Publicacao cancelada. Nenhuma alteracao enviada.
goto :cleanup

:cleanup
if exist "%STAGE%\.git" rmdir /s /q "%STAGE%"
pause
exit /b 0

:fail
echo.
echo Publicacao nao concluida.
if defined STAGE if exist "%STAGE%" echo Copia temporaria preservada em "%STAGE%"
pause
exit /b 1
