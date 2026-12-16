@echo off
rem Wrapper to call Flutter via 8.3 short path (avoids spaces in "Flutter Projects")
set "FLUTTER_ROOT=C:\Users\Panda\FLUTTE~1\flutter"
"%FLUTTER_ROOT%\bin\flutter.bat" %*
