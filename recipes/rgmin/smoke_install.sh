#!/usr/bin/env bash
# Installed C and C++ API smoke. eOn includes xts.h; new code includes rgmin.h.
set -euo pipefail

: "${CC:?}"
: "${CXX:?}"
: "${PREFIX:?}"

export PKG_CONFIG_PATH="${PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"

if [[ -e "${PREFIX}/lib/librgmin.a" ]]; then
  echo "static library was installed" >&2
  exit 1
fi

version="$(pkg-config --modversion rgmin)"
alias_version="$(pkg-config --modversion xtsci-optimize)"
if [[ "${version}" != "${alias_version}" ]]; then
  echo "modversion rgmin=${version} xtsci-optimize=${alias_version}" >&2
  exit 1
fi
rgmin_libs="$(pkg-config --libs rgmin)"
alias_libs="$(pkg-config --libs xtsci-optimize)"
if [[ "${rgmin_libs}" != "${alias_libs}" ]]; then
  echo "pkg-config libs differ: ${rgmin_libs} vs ${alias_libs}" >&2
  exit 1
fi

export LD_LIBRARY_PATH="${PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
if [[ "$(uname -s)" == "Darwin" ]]; then
  export DYLD_LIBRARY_PATH="${PREFIX}/lib${DYLD_LIBRARY_PATH:+:${DYLD_LIBRARY_PATH}}"
fi
cflags="$(pkg-config --cflags rgmin)"

cat > smoke_c.c <<'EOF'
#include <xts.h>

#include <stdio.h>

int main(void) {
    const char *version = xts_version();
    xts_abi_stamp_t stamp = xts_abi_stamp();
    if (version == 0 || xts_abi_compatible(&stamp) == 0) {
        return 1;
    }
    if (XTS_ABI_VERSION_MINOR < 10) {
        return 2;
    }
    fputs(version, stdout);
    return 0;
}
EOF

cat > smoke_cxx.cpp <<'EOF'
#include <rgmin/optimize.hpp>
#include <xts/optimize.hpp>

#include <cstdio>
#include <cstring>

int main() {
    const char *a = rgmin::version();
    const char *b = xts::optimize::version();
    if (a == nullptr || b == nullptr || std::strcmp(a, b) != 0) {
        return 1;
    }
    std::fputs(a, stdout);
    return 0;
}
EOF

# pkg-config emits split -I/-L/-l flags. The prefix has no spaces.
# shellcheck disable=SC2086
"${CC}" -std=c11 ${cflags} -o smoke_c smoke_c.c ${rgmin_libs} -Wl,-rpath,"${PREFIX}/lib"
# shellcheck disable=SC2086
"${CXX}" -std=c++17 ${cflags} -o smoke_cxx smoke_cxx.cpp ${rgmin_libs} -Wl,-rpath,"${PREFIX}/lib"

got_c="$(./smoke_c)"
got_cxx="$(./smoke_cxx)"
if [[ "${got_c}" != "${version}" || "${got_cxx}" != "${version}" ]]; then
  echo "C=${got_c} C++=${got_cxx} pkg-config=${version}" >&2
  exit 1
fi
printf 'installed API smoke %s\n' "${got_c}"
