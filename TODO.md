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

### MOLD-2 · P2 · The Linux releases need the host's musl loader

- **Area:** Release
- **Where:** the `mold-musl` release workflow and its musl build settings
- **Problem:** `bin/mold` in `mold-musl-3.1.0-5464524` is a dynamic PIE: it names `/lib/ld-musl-x86_64.so.1` as its interpreter and needs `libc.musl-x86_64.so.1` (read with `readelf -d`, 2026-12-25). It can't run on a glibc host, and the fleet requires owned Linux tools to be static musl programs with no interpreter.
- **Recommendation:** Link the release as a static PIE and make the release job fail when the program has an interpreter or a `NEEDED` entry. Rust's musl target links static by default, so look first for the setting that turns it off. Compare link time with the current release, because a static program also changes the allocator's libc.
- **Acceptance:** Both Linux archives hold a static PIE, the same check runs in the release job, and linking `xsht` takes no longer than with 3.1.0.
- **Fix with:** root-cause
- **Effort:** S

