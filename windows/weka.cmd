@echo off
rem Runs WEKA inside the acceleratedWEKA WSL distribution.
wsl.exe -d acceleratedWEKA -u root --exec /opt/accelweka/bin/weka %*
