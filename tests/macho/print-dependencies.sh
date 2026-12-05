#!/bin/bash
source "$(dirname "$0")"/common.inc

cat <<EOF | $CC -o $t/a.o -c -xc -
#include <stdio.h>
void hello() {
  printf("Hello world\n");
}
EOF

cat <<EOF | $CC -o $t/b.o -c -xc -
void hello();
int main() {
  hello();
}
EOF

$CC --ld-path=$mold -o $t/exe $t/a.o $t/b.o -Wl,--print-dependencies > $t/log

grep -Eq '/a\.o[[:space:]].*libSystem[^[:space:]]+[[:space:]]u[[:space:]]_printf' $t/log
grep -Eq '/b\.o[[:space:]].*a\.o[[:space:]]u[[:space:]]_hello' $t/log
