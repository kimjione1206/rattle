#!/bin/bash
# Compiles some first programs with the finished compiler, runs them and compares their output.
set -uo pipefail
cd "$(dirname "$0")/../../rattle"
libs=core,os,access,heap,global,alloc,std

bazel build --output_groups=code //library/{core,os,access,heap,global,alloc,std} || exit 1
interfaces=$(for c in ${libs//,/ }; do echo $c=bazel-bin/library/$c/$c.rti; done)

failed=0
for program in qc_checklist bank grades; do
  echo "===== $program"
  build/rattle build --unproved --crate-name $program --output build/$program --library-crates $libs \
    $interfaces $program=tests/first_programs/$program/src/main.rt,core,std || { failed=1; continue; }
  file build/$program
  build/$program > build/$program.out; echo "exited with $?"
  cat build/$program.out
  if diff tests/first_programs/$program/expected.txt build/$program.out; then
    echo "SAME as expected.txt"
  else
    echo "DIFFERENT from expected.txt"; failed=1
  fi
done
exit $failed
