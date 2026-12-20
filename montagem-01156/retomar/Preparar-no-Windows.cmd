@echo off
setlocal
pushd "%~dp0"
where py >nul 2>nul
if errorlevel 1 (
    python -X utf8 iniciar.py
) else (
    py -3 -X utf8 iniciar.py
)
if errorlevel 1 echo O processo nao foi concluido. Confira as mensagens acima.
popd
pause
endlocal
