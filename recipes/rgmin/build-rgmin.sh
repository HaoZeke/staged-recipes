#!/usr/bin/env bash
# Nanobind extension. It links the Rust staticlib itself and does not use librgmin.
set -euo pipefail

: "${PYTHON:?}"
: "${SRC_DIR:?}"

export CARGO_HOME="${SRC_DIR}/.cargo-home"
mkdir -p "${CARGO_HOME}"
export CARGO_PROFILE_RELEASE_STRIP="${CARGO_PROFILE_RELEASE_STRIP:-symbols}"

# Native rust activation sets CARGO_BUILD_TARGET. Corrosion has to use that
# triple too, or it looks in target/release while cargo wrote target/<triple>.
if [[ -n "${CARGO_BUILD_TARGET:-}" ]]; then
  CMAKE_ARGS="${CMAKE_ARGS:-} -DRust_CARGO_TARGET=${CARGO_BUILD_TARGET}"
  export CMAKE_ARGS
fi

cargo-bundle-licenses --format yaml --output THIRDPARTY.yml
"${PYTHON}" -m pip install . --no-deps --no-build-isolation -vv
