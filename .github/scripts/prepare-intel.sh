#!/bin/bash
# macos-26-intel includes LLVM 20, CMake, Ninja, pkgconf, OpenSSL 3, zstd
# and rustup. Unversioned LLVM and Rust would trigger source builds.
set -euo pipefail

export HOMEBREW_NO_INSTALL_UPGRADE=1
export HOMEBREW_NO_INSTALLED_DEPENDENTS_CHECK=1
llvm="$(brew --prefix llvm@20)"
test -x "$llvm/bin/llvm-objcopy"
brew install dtc bison mtools
# lld@20 links against the runner's LLVM and zstd. Avoid upgrading the
# entire CMake toolchain just to install this versioned linker.
test -f "$llvm/lib/libLLVM.dylib"
test -f "$(brew --prefix zstd)/lib/libzstd.dylib"
brew install --ignore-dependencies --force-bottle lld@20 || brew install --ignore-dependencies lld@20
lld="$(brew --prefix lld@20)"
"$lld/bin/lld-link" --version

# Device scripts use brew --prefix llvm and UniXNU searches the opt paths.
for name in llvm lld; do
  dest="$(brew --prefix)/opt/$name"
  if [ ! -e "$dest" ]; then
    ln -s "$(brew --prefix "$name@20")" "$dest"
  fi
done
test -x "$(brew --prefix llvm)/bin/llvm-objcopy"
test -x "$(brew --prefix lld)/bin/lld-link"

tools="$RUNNER_TEMP/sheng-tools"
mkdir -p "$tools/bin"
cd "$tools"
curl -fsSL --retry 3 -o ipsw.tar.gz https://github.com/blacktop/ipsw/releases/download/v3.1.764/ipsw_3.1.764_macOS_x86_64.tar.gz
curl -fsSL --retry 3 -o glslang.tar.gz https://github.com/KhronosGroup/glslang/releases/download/16.7.0/glslang-16.7.0-macos-universal-release.tar.gz
shasum -a 256 -c <<'SUMS'
8aee35509bc6798878433923006f846156e83046a12965e37946c3c333e55ec1  ipsw.tar.gz
acda3719606175cb4617ef6b510ddf5048d46b9106c7c4482c377b176cb43972  glslang.tar.gz
SUMS
tar -xzf ipsw.tar.gz -C bin ipsw
tar -xzf glslang.tar.gz bin/glslang bin/glslangValidator
bin/ipsw version
bin/glslang --version
echo "$tools/bin" >> "$GITHUB_PATH"
