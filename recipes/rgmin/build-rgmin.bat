@echo on
setlocal EnableExtensions

if not defined PYTHON exit /b 1
if not defined SRC_DIR exit /b 1

set "CARGO_HOME=%SRC_DIR%\.cargo-home"
if not exist "%CARGO_HOME%" mkdir "%CARGO_HOME%"
if not defined CARGO_PROFILE_RELEASE_STRIP set "CARGO_PROFILE_RELEASE_STRIP=symbols"

if defined CARGO_BUILD_TARGET (
  set "CMAKE_ARGS=%CMAKE_ARGS% -DRust_CARGO_TARGET=%CARGO_BUILD_TARGET%"
)

cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
if errorlevel 1 exit /b 1

"%PYTHON%" -m pip install . --no-deps --no-build-isolation -vv
if errorlevel 1 exit /b 1

endlocal
