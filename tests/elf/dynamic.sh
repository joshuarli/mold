#!/usr/bin/env bash
. $(dirname $0)/common.inc

echo '.globl main; main:' | $CC -o $t/a.o -c -x assembler -

$CC -B. -o $t/exe $t/a.o

readelf --dynamic $t/exe | grep -E 'Shared library:.*\blibc\b'

readelf -W --dyn-syms --use-dynamic $t/exe |
  grep -E 'FUNC[[:space:]]+GLOBAL[[:space:]]+DEFAULT.*UND[[:space:]]+__libc_start'
