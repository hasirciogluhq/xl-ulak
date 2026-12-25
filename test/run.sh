#!/usr/bin/env bash
# Runs the `@test` functions of src and a short round of the fuzzer, compares what examples/*.xl print with test/<name>.out, and
# checks that every program in test/refused is refused with the text of its first line.
#   test/run.sh [xlc] [stdlib dir]        (defaults: $XLC, else `xlc` on PATH; $XLANG_STD)
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
# Git Bash on Windows: xlc is a Windows program and needs `D:/a/...`, not `/d/a/...`.
command -v cygpath >/dev/null 2>&1 && root=$(cygpath -m "$root")
xlc=${1:-${XLC:-xlc}}
std=${2:-${XLANG_STD:?the stdlib directory: test/run.sh <xlc> <std> or XLANG_STD}}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
exe=; case "$(uname -s)" in MINGW* | MSYS* | CYGWIN*) exe=.exe ;; esac
pass=0; fail=0
# The package is imported by its name, as a program does: what `@ulak` writes names it too.
build() { "$xlc" "$1" -M "std=$std" --import std -DfeatureDefaultAllocator=true -M "github.com/hasirciogluhq/xl-ulak=$root/src" "${@:3}" -o "$2"; }

if build "$root/src/index.xl" "$work/unit$exe" --test && "$work/unit$exe"; then pass=$((pass + 1)); else echo "FAIL [unit]"; fail=$((fail + 1)); fi

for src in "$root"/test/fuzz.xl "$root"/examples/*.xl; do
  name=$(basename "$src" .xl)
  if ! build "$src" "$work/$name$exe" 2>"$work/$name.err"; then
    echo "FAIL [$name] build"; cat "$work/$name.err"; fail=$((fail + 1)); continue
  fi
  out=$("$work/$name$exe" 2>&1); code=$?
  want=$root/test/$name.out
  if [ "$code" = 0 ] && { [ ! -f "$want" ] || [ "$out" = "$(tr -d '\r' <"$want")" ]; }; then
    echo "ok   [$name]"; pass=$((pass + 1))
  else
    echo "FAIL [$name] exit $code"; echo "$out"; fail=$((fail + 1))
  fi
done

for src in "$root"/test/refused/*.xl; do
  name=$(basename "$src" .xl)
  want=$(head -1 "$src" | tr -d '\r' | sed 's|^// expect: ||')
  if build "$src" "$work/refused$exe" >"$work/err" 2>&1; then
    echo "FAIL [refused/$name] it builds"; fail=$((fail + 1))
  elif grep -qF -- "$want" "$work/err"; then
    echo "ok   [refused/$name]"; pass=$((pass + 1))
  else
    echo "FAIL [refused/$name] another error than: $want"; cat "$work/err"; fail=$((fail + 1))
  fi
done

echo "$pass passed, $fail failed"
[ "$fail" = 0 ]
