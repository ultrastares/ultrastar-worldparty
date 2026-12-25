@echo off
cd /d "%~1\src"
if errorlevel 1 exit /b 1
set /p USWP_VERSION=<..\VERSION
if %2==compile-dll (
    if not exist ..\build mkdir ..\build
    if errorlevel 1 exit /b 1
    if exist ..\build\*.ppu del /q ..\build\*.ppu
    if exist ..\build\*.ppu (
        echo Could not remove compiled units from ..\build
        exit /b 1
    )
    fpc -Px86_64 -Twin64 -B webSDK\ultrastares.dpr -o..\game\webs\ultrastares.dll -FU..\build -O4 -MObjFPC || exit /b 1
    exit /b 0
)
if not %2==execute if not %2==execute-debug (
    if not %2==compile-debug if not %2==compile-debug-execute (
        set name=WorldParty
        set parameters=-O4 -Xs
    )
    if not %2==compile if not %2==compile-execute (
        set name=WorldPartyDebug
        set parameters=-g -gl -dDEBUG_MODE
    )
    if not exist ..\build mkdir ..\build
    if errorlevel 1 exit /b 1
    if exist ..\build\*.ppu del /q ..\build\*.ppu
    if exist ..\build\*.ppu (
        echo Could not remove compiled units from ..\build
        exit /b 1
    )
    call fpc -Px86_64 -Twin64 -B WorldParty.dpr -FE..\game -FU..\build %%parameters%% -o%%name%%.exe || exit /b 1
)
if not %2==compile if not %2==compile-debug (
    if not %2==compile-execute if not %2==execute if exist ..\game\WorldPartyDebug.exe start ""  ..\game\WorldPartyDebug.exe -Benchmark
    if not %2==compile-debug-execute if not %2==execute-debug if exist ..\game\WorldParty.exe start ""  ..\game\WorldParty.exe -Benchmark
)
echo %2
