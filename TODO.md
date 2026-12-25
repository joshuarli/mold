Prefix: MOLD
Next: 3
### MOLD-1 · P2 · Mach-O links fail on Objective-C class stub symbols from clang 23

- **Area:** Mach-O · Objective-C
- **Where:** macho/objc.rs `create_objc_msgsend_stubs`; macho/chunks/objc_stubs.rs; macho/arm64.rs `write_objc_stubs`
- **Problem:** Clang 23 calls class methods through undefined `_objc_msgSendClass$<selector>$_OBJC_CLASS_$_<Class>` symbols and leaves the functions to the linker. Apple's ld creates them in `__TEXT,__objc_clsstubs`; mold 3.1.0 and upstream main at 7a88ce3f stop with `undefined symbol`. Ghostty's app link fails on seven of them, and any link of Objective-C code compiled by Zig 0.17.1 (clang 23.1.5) that calls a class method can fail the same way. The design has the full reproduction and Apple's stub layout.
- **Recommendation:** Create the stubs as Apple's ld does, in a second chunk beside `__objc_stubs` that shares its selector tail: an estimated 150 to 250 lines and a test. Check whether upstream has fixed it first.
- **Acceptance:** The design's reproduction links and exits 0 with mold for the normal and `-objc_stubs_small` forms; a tests/macho script covers a class from a dylib, from an archive member nothing else references, and an undefined class; Ghostty's app links with mold without a shim.
- **Fix with:** reference-parity
- **Effort:** M
- **Design:** docs/rfc/MOLD-1-objc-class-stubs.md

### MOLD-2 · P4 · The Linux releases need the host's musl loader

- **Area:** Release
- **Where:** `.cargo/config.toml` (`-crt-static` for musl); `dist.sh --verify-musl`
- **Problem:** `bin/mold` in the `mold-musl` releases names `/lib/ld-musl-x86_64.so.1` as its interpreter, so it runs only where musl is installed. The fleet requires owned Linux tools to be static programs. This is on purpose: a static program can't `dlopen()` the GCC and LLVM link-time optimization plugins.
- **Recommendation:** Find out whether any fleet build gives mold an LTO plugin. If none does, publish static programs and drop the plugin. If one does, record mold as an exception in stuff's static musl policy. Hosts and images that use mold today all have musl, so nothing is broken meanwhile.
- **Fix with:** none
- **Effort:** S
