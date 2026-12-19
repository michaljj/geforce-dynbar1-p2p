#!/bin/bash
# SPDX-License-Identifier: MIT
# build-check.sh: the checks .github/workflows/build.yml runs, with no GPU. Run as root in a fresh container: it
# installs what it needs with apt and builds in a copy (the checkout is not touched).
#   modules     the five kernel modules built as the P2P guide's readers build them (`make modules`), in ubuntu:26.04
#               against Ubuntu's current kernel headers, so a kernel update that breaks the build shows the day it ships
#   integrity   contrib/integrity/p2p-integrity.cu built and self-tested with contrib/integrity/build.sh, in NVIDIA's
#               CUDA image (the test p2p-check.sh --integrity runs)
#   scripts     every shell script under contrib/ through bash -n and shellcheck, every severity but three codes
#               the scripts use on purpose: SC2015 (a && b || c), SC2317 (functions reached through traps and
#               indirect calls), SC2119 (functions called without arguments on purpose)
# Locally: docker run --rm -v "$PWD:/src:ro" ubuntu:26.04 /src/.github/ci/build-check.sh modules
set -eu
R=$(cd "$(dirname "$(readlink -f "$0")")/../.." && pwd)
export DEBIAN_FRONTEND=noninteractive
W=$(mktemp -d)
apt_in() { apt-get update -qq > "$W/apt.log" 2>&1 && apt-get install -y -qq --no-install-recommends "$@" >> "$W/apt.log" 2>&1 ||
  { tail -n 30 "$W/apt.log"; exit 1; }; }
fail() { echo "FAILED: $*"; exit 1; }

case ${1:?usage: build-check.sh modules | integrity | scripts} in
modules)
  # procedure step 7's packages, less the ones a build in a container does not use (git, dkms, pciutils)
  apt_in build-essential linux-headers-generic pahole kmod ca-certificates
  K=$(ls -d /lib/modules/*/build 2>/dev/null | sed 's|^/lib/modules/||; s|/build$||' | sort -V | tail -n 1)
  [ -n "$K" ] || fail "no kernel headers"
  V=$(sed -n 's/^NVIDIA_VERSION = //p' "$R/version.mk")
  echo "driver $V, kernel headers $K, $(nproc) CPUs"
  mkdir "$W/src" && (cd "$R" && tar --exclude=.git -cf - .) | tar -xf - -C "$W/src"
  cd "$W/src"
  t0=$(date +%s)
  # step 10: make modules (SYSSRC: the container's kernel is not the one the headers are for)
  make modules -j"$(nproc)" SYSSRC="/lib/modules/$K/build" > "$W/build.log" 2>&1 ||
    { grep -E '(error|Error)[: ]' "$W/build.log" | head -n 20; tail -n 20 "$W/build.log"; fail "the modules do not build against $K"; }
  for m in nvidia nvidia-modeset nvidia-drm nvidia-uvm nvidia-peermem; do
    f=kernel-open/$m.ko
    [ -f "$f" ] || fail "$f is missing"
    [ "$(modinfo -F version "$f")" = "$V" ] || fail "$f is not version $V"
    case $(modinfo -F vermagic "$f") in "$K "*) ;; *) fail "$f is not built for $K" ;; esac
  done
  echo "OK: five modules, driver $V, kernel $K, in $(( $(date +%s) - t0 )) s"
  ;;
integrity)
  [ -x /usr/local/cuda/bin/nvcc ] || fail "no /usr/local/cuda/bin/nvcc: run it in NVIDIA's CUDA devel image"
  NVCC=/usr/local/cuda/bin/nvcc bash "$R/contrib/integrity/build.sh" "$W/p2p-integrity" > "$W/build.log" 2>&1 ||
    { cat "$W/build.log"; fail "p2p-integrity does not build or its self-test fails"; }
  grep -E '^Cuda compilation|^\+ ' "$W/build.log"
  echo "OK: p2p-integrity built and self-tested with $(/usr/local/cuda/bin/nvcc --version | tail -n 1)"
  ;;
scripts)
  command -v shellcheck > /dev/null || apt_in shellcheck
  n=0
  while IFS= read -r f; do
    n=$((n + 1))
    bash -n "$f" || fail "$f: bash -n"
  done < <(find "$R/contrib" -type f -name '*.sh' | sort)
  [ "$n" -gt 0 ] || fail "no scripts under contrib/"
  find "$R/contrib" -type f -name '*.sh' -print0 | sort -z | xargs -0 shellcheck -x -P SCRIPTDIR -e SC2015,SC2317,SC2119 || fail "shellcheck"
  echo "OK: $n scripts, bash -n and $(shellcheck --version | sed -n 's/^version: /shellcheck /p')"
  ;;
*) fail "unknown check $1" ;;
esac
