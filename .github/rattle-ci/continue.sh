#!/bin/bash
# Runs the stages of rattle/bootstrap.sh one after another, skipping those an earlier run finished.
# Stage 1 picks up where it stopped by itself; a later stage that was cut off starts over.
set -euo pipefail
cd "$(dirname "$0")/../../rattle"
source bootstrap/steps.sh
export ANTT_CACHE_DIR=$PWD/build/stage1/antt-cache
mkdir -p build/stage{1..5} build/done

todo() {
  if [ -e "build/done/$1" ]; then echo "== stage $1: done earlier"; return 1; fi
  echo "== stage $1: start $(date -u +%H:%M:%S)"
}
finish() { touch "build/done/$1"; echo "== stage $1: done $(date -u +%H:%M:%S)"; }

if todo 0; then
  build_antt
  generate_sources
  bootstrap/mounts/generate.sh
  finish 0
fi
if todo 1; then
  compile_with_antt build/stage1/bootstrap
  finish 1
fi
if todo 2; then
  rm -rf build/stage2 && mkdir build/stage2
  compile_with_prover build/stage1/bootstrap build/stage2
  build_image
  link build/stage1/bootstrap build/stage2 rattle --image $image
  finish 2
fi
if todo 3; then
  rm -rf build/stage3 && mkdir build/stage3
  optimize build/stage2/rattle build/stage3
  link build/stage2/rattle build/stage3 rattle --image $image
  finish 3
fi
for stage in 4 5; do
  if todo $stage; then
    rm -rf build/stage$stage && mkdir build/stage$stage
    optimize build/stage$((stage - 1))/rattle build/stage$stage -O3 --profile compiler/cli/rattle/profile.txt
    link build/stage$((stage - 1))/rattle build/stage$stage rattle --image $image
    finish $stage
  fi
done
if todo install; then
  diff --recursive --brief build/stage4 build/stage5
  install build/stage5/rattle build/rattle
  sha256sum build/rattle
  finish install
fi
