@echo off
setlocal
cd /d "%~dp0"
echo Add recipes from your local Tekkit SMP modpack.
echo Do not download or change mods. Existing recipe catalog is retained.
set /p "MODPATH=Full path to Tekkit SMP mods folder (Enter to skip): "
if not "%MODPATH%"=="" python "%~dp0import_recipes.py" "%MODPATH%" -o "%~dp0storage_recipes.db"
echo.
echo Optional: /ct recipes in your own singleplayer world generates crafttweaker.log.
set /p "LOGPATH=Full path to crafttweaker.log (Enter to skip): "
if not "%LOGPATH%"=="" python "%~dp0import_ct_log.py" "%LOGPATH%" -o "%~dp0storage_recipes.db"
echo.
echo Copy updated storage_recipes.db to the Minecraft host computer.
pause
