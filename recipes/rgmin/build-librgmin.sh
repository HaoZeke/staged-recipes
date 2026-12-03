#!/usr/bin/env bash
# Shared C ABI. cargo-c installs rgmin.pc; eOn 3.x still calls
# dependency('xtsci-optimize'), so the same file is also installed under that name.
set -euo pipefail

: "${PREFIX:?}"
: "${PKG_VERSION:?}"
: "${RECIPE_DIR:?}"

export CARGO_HOME="${SRC_DIR:?}/.cargo-home"
mkdir -p "${CARGO_HOME}"

# The crate release profile already sets thin LTO. Strip debug symbols only.
export CARGO_PROFILE_RELEASE_STRIP="${CARGO_PROFILE_RELEASE_STRIP:-symbols}"

# capi exports the C ABI (it is not a default feature). simd stays on because
# it is a default feature. highs, slepc, primme, chase, libkrylov, readcon
# and periodic-product are left off.
args=(
  auditable cinstall
  --locked
  --prefix "${PREFIX}"
  --libdir "${PREFIX}/lib"
  --includedir "${PREFIX}/include"
  --pkgconfigdir "${PREFIX}/lib/pkgconfig"
  --library-type cdylib
  --features capi
)
if [[ -n "${CARGO_BUILD_TARGET:-}" ]]; then
  args+=(--target "${CARGO_BUILD_TARGET}")
fi
cargo "${args[@]}"

cargo-bundle-licenses --format yaml --output THIRDPARTY.yml

# Do not ship the static archive (CFEP-18). cdylib is the library consumers link.
rm -f "${PREFIX}/lib/librgmin.a"

pc="${PREFIX}/lib/pkgconfig/rgmin.pc"
if [[ ! -f "${pc}" ]]; then
  echo "rgmin.pc was not installed at ${pc}" >&2
  find "${PREFIX}" -name '*.pc' -print >&2 || true
  exit 1
fi
python "${RECIPE_DIR}/alias_pkgconfig.py" \
  "${pc}" \
  "${PREFIX}/lib/pkgconfig/xtsci-optimize.pc" \
  "${PKG_VERSION}"

python - "${PREFIX}" "${PKG_VERSION}" <<'PY'
import pathlib
import sys

prefix = pathlib.Path(sys.argv[1])
version = sys.argv[2]
major, minor, patch = version.split(".")
header = (prefix / "include" / "rgmin.h").read_text(encoding="utf-8")
for macro, value in (
    ("RGMIN_H_MAJOR", major),
    ("RGMIN_H_MINOR", minor),
    ("RGMIN_H_PATCH", patch),
):
    needle = f"#define {macro} {value}"
    if needle not in header:
        raise SystemExit(f"installed rgmin.h has no {needle}")
for relative in (
    "include/rgmin.h",
    "include/xts.h",
    "include/dlpack/dlpack.h",
    "include/rgmin/optimize.hpp",
    "include/xts/optimize.hpp",
    "include/rgbind/rgbind.hpp",
    "lib/pkgconfig/rgmin.pc",
    "lib/pkgconfig/xtsci-optimize.pc",
):
    path = prefix / relative
    if not path.is_file():
        raise SystemExit(f"missing {path}")
if not (prefix / "lib" / "librgmin.so").exists() and not (
    prefix / "lib" / "librgmin.dylib"
).exists():
    raise SystemExit(f"no shared library under {prefix / 'lib'}")
print(f"librgmin {version} installed")
PY

if [[ "$(uname -s)" == "Darwin" ]]; then
  shopt -s nullglob
  for dylib in "${PREFIX}/lib/"librgmin*.dylib; do
    if [[ -L "${dylib}" ]]; then
      continue
    fi
    install_name_tool -id "@rpath/$(basename "${dylib}")" "${dylib}"
  done
  shopt -u nullglob
fi
