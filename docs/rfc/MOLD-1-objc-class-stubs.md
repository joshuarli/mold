# MOLD-1: Synthesize Objective-C class stubs

Status: draft

## Summary

Clang 23 can call a class method through an undefined symbol named
`_objc_msgSendClass$<selector>$_OBJC_CLASS_$_<Class>`. The linker must create that
function, as it already must for `_objc_msgSend$<selector>`. Apple's `ld` does, in
`__TEXT,__objc_clsstubs`. Mold 3.1.0 reports the symbol as undefined, so the link
fails. No wrong output is possible.

## Motivation

Zig 0.17.1 carries clang 23.1.5 and emits these symbols for arm64 macOS. Ghostty's app link
at `a355956f4` fails on seven of them, all from `imgui_impl_metal.o` in
`libghostty-internal.a`: `allocWithZone:` and `class` on FramebufferDescriptor, `array` on
NSMutableArray, `dictionary` on NSMutableDictionary, `layer` on CAMetalLayer,
`texture2DDescriptorWithPixelFormat:width:height:mipmapped:` on MTLTextureDescriptor
and `vertexDescriptor` on MTLVertexDescriptor. With an object that defines the seven
functions by hand, mold links the app and it runs. Apple clang 21 (clang-2100.4.1.1)
does not emit them for deployment targets 13, 15, 26 or 27, so Xcode builds are not
affected today.

Checked on 2026-12-25: upstream `rui314/mold` at
`7a88ce3f815e630f912d5d078120aeaf47fa635e` has no code that creates them. It knows
`__objc_clsstubs` only as the name of an input section with code.

### Reproduction

Any arm64 Mac with Xcode; no Zig needed. Save this as `s.s`:

```asm
.section __TEXT,__text,regular,pure_instructions
.build_version macos, 13, 0
.globl _main
.p2align 2
_main:
  stp x29, x30, [sp, #-16]!
  mov x29, sp
  bl "_objc_msgSendClass$new$_OBJC_CLASS_$_NSObject"
  cmp x0, #0
  cset w0, eq
  ldp x29, x30, [sp], #16
  ret
.section __DATA,__objc_imageinfo,regular,no_dead_strip
.long 0
.long 64
```

```sh
clang -c s.s -o s.o
clang -target arm64-apple-macos13.0 s.o -framework Foundation -o ok && ./ok
clang -target arm64-apple-macos13.0 --ld-path="$(command -v ld64.mold)" \
  s.o -framework Foundation -o bad
```

With Xcode 27.2 on macOS 27.3, Apple's `ld` (ld-27106.1) links and `./ok` exits 0. Mold 3.1.0
(`546452484976e727f83d326bd576ef500108c30e`) prints:

```text
mold: error: undefined symbol: s.o: _objc_msgSendClass$new$_OBJC_CLASS_$_NSObject
clang: error: linker command failed with exit code 1 (use -v to see invocation)
```

From C, this file gives `_objc_msgSendClass$array$_OBJC_CLASS_$_NSMutableArray`:

```objc
#import <Foundation/Foundation.h>
int main(void) {
  NSMutableArray *a = [NSMutableArray array];
  [a addObject:@"x"];
  printf("%lu\n", (unsigned long)a.count);
}
```

```sh
SDK=$(xcrun --show-sdk-path)
zig cc -w -Os -target aarch64-macos.13.0 -isysroot "$SDK" -I"$SDK/usr/include" \
  -F"$SDK/System/Library/Frameworks" -c a.m
```

## Design

Apple's stub for the reproduction, from `otool -v -s __TEXT __objc_clsstubs ok`:

```text
_objc_msgSendClass$new$_OBJC_CLASS_$_NSObject:
adrp x0, ...   ; ldr x0, [x0, #0x8]     __got slot of _OBJC_CLASS_$_NSObject
adrp x1, ...   ; ldr x1, [x1]           __objc_selrefs slot of "new"
adrp x16, ...  ; ldr x16, [x16, #0x10]  __got slot of _objc_msgSend
br   x16
brk  #0x1
```

It is the 32-byte `__objc_stubs` entry with a load of the class in front, in place of
two of its three `brk` instructions. The section is 32-byte aligned with flags
`0x80000400`, and the symbol is a local private external. With `-objc_stubs_small`
the entry is 20 bytes: the same four loads, then `b _objc_msgSend`. The selector slots join
the `__objc_selrefs` tail that the selector stubs use.

The change is modest. `macho/chunks/objc_stubs.rs`, which does the same job for
selector stubs, is 184 lines. A second chunk beside it that shares its selector tail is an
estimated 150 to 250 lines, plus a test. It touches:

- `macho/objc.rs`: collect the symbols and split each name at `$_OBJC_CLASS_$_`;
  drop dead entries; mark the class symbol as needing a GOT slot
- `macho/arm64.rs` and `macho/arch.rs`: write both entry forms
- `macho/chunks/mod.rs`, `macho/context.rs`, `macho/passes.rs` and
  `macho/chunks/symtab.rs`: register, size, order and name the chunk
- `macho/symbol.rs` and `macho/thunks.rs`: branch targets and range
- `macho/chunks/split_info.rs` and `macho/dead_strip.rs`: the new references

The part that needs care is the class symbol. An object that only calls a class method
has no reference to `_OBJC_CLASS_$_<Class>`, as the reproduction shows. The linker has
to add that reference itself, early enough to load an archive member that defines
the class, to keep the class alive under `-dead_strip`, and to report it when nothing defines it.
`create_objc_msgsend_stubs` runs after symbol resolution and gets `_objc_msgSend` from a
dylib only, so its method does not cover this.

## Alternatives considered

- Put the entries in `__objc_stubs`. It saves the second chunk but differs from
  Apple's layout, which mold otherwise follows.
- Turn the stubs off in the compiler. The clang driver in Zig 0.17.1 contains
  `-fno-objc-msgsend-class-selector-stubs`, but `zig cc` rejects the option.

## Open questions

- Which file Apple's `ld` names in the error when the class is not defined.
- Whether clang emits these symbols for x86-64 or arm64e. Neither was tried.

## Decision

None yet.
