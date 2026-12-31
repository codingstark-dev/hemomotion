#!/bin/sh
# Build both examples into bin/, tuned for this machine and guided by a profile of themselves.
# The profile needs an llvm-profdata that reads the compiler's format: Xcode's does.
# Without one this falls back to a plain release build, a few percent slower.
set -eu
cd "$(dirname "$0")/.."
export BLOOD_CPU=native
mkdir -p bin out/pgo
if ! xcrun -f llvm-profdata >/dev/null 2>&1; then
    for s in scene scene3d; do blood build --release hemomotion.examples.$s.main -o bin/$s; done
    exit
fi
rm -f out/pgo/*
for s in scene scene3d; do
    blood build --opt 3 --lto thin --pgo generate=out/pgo hemomotion.examples.$s.main -o out/pgo/$s >/dev/null
    BLOOD_THREADS=1 LLVM_PROFILE_FILE=out/pgo/$s.profraw out/pgo/$s render out/pgo/$s.mp4
done
xcrun llvm-profdata merge -o out/pgo/merged.profdata out/pgo/*.profraw
for s in scene scene3d; do
    blood build --opt 3 --lto thin --pgo use=out/pgo/merged.profdata hemomotion.examples.$s.main -o bin/$s 2>/dev/null
done
