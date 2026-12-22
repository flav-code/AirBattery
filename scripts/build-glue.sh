#!/bin/zsh
# Rebuilds the bundled libimobiledevice-glue: release 1.0.0, the one the other bundled
# libraries expect, plus the upstream fix dd242cb. Without it, a Mac that has VPN tunnels
# connects to the iPhone through a tunnel instead of the Wi-Fi, so the iPhone and its
# Apple Watch are only read over USB.
set -euo pipefail

lib=${0:A:h:h}/AirBattery/libimobiledevice/lib
work=$(mktemp -d)
trap 'rm -rf $work' EXIT

git clone -q https://github.com/libimobiledevice/libimobiledevice-glue.git $work/glue
git -C $work/glue checkout -q 1.0.0
git -C $work/glue show dd242cb9106c22ccc9309e9c15b3e6b79b2a5ccf -- src/socket.c | git -C $work/glue apply
git clone -q --depth 1 --branch 2.3.0 https://github.com/libimobiledevice/libplist.git $work/plist

clang -dynamiclib -O2 -arch arm64 -arch x86_64 -mmacosx-version-min=12.0 \
  -fsigned-char -fvisibility=hidden -DHAVE_FVISIBILITY -DHAVE_ATTRIBUTE_CONSTRUCTOR \
  -DHAVE_GETIFADDRS -DHAVE_PTHREAD_CANCEL -DHAVE_STPCPY \
  -D__LITTLE_ENDIAN=1234 -D__BIG_ENDIAN=4321 -D__BYTE_ORDER=1234 \
  -I $work/glue/include -I $work/plist/include $work/glue/src/*.c $lib/libplist-2.0.4.dylib \
  -install_name @executable_path/../lib/libimobiledevice-glue-1.0.0.dylib \
  -compatibility_version 1.0.0 -current_version 1.0.0 \
  -o $lib/libimobiledevice-glue-1.0.0.dylib
codesign -f -s - $lib/libimobiledevice-glue-1.0.0.dylib
