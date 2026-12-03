@echo on
setlocal EnableExtensions

if not defined LIBRARY_PREFIX exit /b 1
if not defined LIBRARY_LIB exit /b 1
if not defined LIBRARY_BIN exit /b 1
if not defined LIBRARY_INC exit /b 1
if not defined PKG_VERSION exit /b 1
if not defined RECIPE_DIR exit /b 1
if not defined SRC_DIR exit /b 1

set "CARGO_HOME=%SRC_DIR%\.cargo-home"
if not exist "%CARGO_HOME%" mkdir "%CARGO_HOME%"
if not defined CARGO_PROFILE_RELEASE_STRIP set "CARGO_PROFILE_RELEASE_STRIP=symbols"

cargo auditable cinstall --locked --prefix "%LIBRARY_PREFIX%" --libdir "%LIBRARY_LIB%" --includedir "%LIBRARY_INC%" --pkgconfigdir "%LIBRARY_LIB%\pkgconfig" --library-type cdylib --features capi
if errorlevel 1 exit /b 1

cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
if errorlevel 1 exit /b 1

if not exist "%LIBRARY_BIN%\rgmin.dll" (
  echo rgmin.dll was not installed
  exit /b 1
)
if exist "%LIBRARY_LIB%\rgmin.dll.lib" (
  move /Y "%LIBRARY_LIB%\rgmin.dll.lib" "%LIBRARY_LIB%\rgmin.lib"
  if errorlevel 1 exit /b 1
)
if not exist "%LIBRARY_LIB%\rgmin.lib" (
  echo rgmin import library was not installed
  exit /b 1
)

python "%RECIPE_DIR%\alias_pkgconfig.py" "%LIBRARY_LIB%\pkgconfig\rgmin.pc" "%LIBRARY_LIB%\pkgconfig\xtsci-optimize.pc" "%PKG_VERSION%"
if errorlevel 1 exit /b 1

python -c "import os, pathlib, sys; p=pathlib.Path(os.environ['LIBRARY_INC'])/'rgmin.h'; v=os.environ['PKG_VERSION'].split('.'); t=p.read_text(encoding='utf-8'); needles=[f'#define RGMIN_H_{n} {x}' for n,x in zip(('MAJOR','MINOR','PATCH'), v)]; missing=[n for n in needles if n not in t]; sys.exit('installed rgmin.h missing ' + ', '.join(missing)) if missing else None"
if errorlevel 1 exit /b 1

endlocal
