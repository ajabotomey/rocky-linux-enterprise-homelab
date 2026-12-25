@echo off
rem Runs push-all.sh with Git's bundled bash, inside the current terminal.
"%ProgramFiles%\Git\bin\bash.exe" "%~dp0push-all.sh" %*
