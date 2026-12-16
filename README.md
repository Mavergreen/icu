# ICU for Mavericks

Modern [ICU](https://icu.unicode.org/) for Mac OS X 10.9 Mavericks.

Programs built for newer macOS often need these updated Unicode text functions to handle word breaks, list and number formatting, collation, etc.

## How to use

For source builds, set `ICU` to the extracted release directory or to
`/usr/local/mavergreen/icu` for an installed copy. Use an absolute path.

```sh
cc -I"$ICU/include" myprogram.c "$ICU/lib/libicucore.dylib" \
   -Xlinker -rpath -Xlinker "$ICU/lib"
```

On Mavericks, `otool -D "$ICU/lib/libicucore.dylib"` on the 79.1-mavericks.13
release printed `@rpath/libicucore.dylib`. The run path above points the
loader at that directory. For a relocatable app, copy the library beside
the executable and use `-Xlinker -rpath -Xlinker @executable_path/.` instead.

Given a binary, relink it with [drydock-macho-rewrite](https://github.com/Mavergreen/drydock):

```
dylib  replace  /usr/lib/libicucore.A.dylib  /usr/local/mavergreen/icu/lib/libicucore.dylib
```

Exported names are Apple's unversioned ones (`ubrk_open`, not `ubrk_open_78`), covering all of ICU's C functions.
The headers also declare ICU's C++ API, but only its C functions are exported, so C++ code must stick to the C API.

Sometimes a program linked with this library will also end up loading Apple's `/usr/lib/libicucore.A.dylib` via a system framework such as CoreFoundation.
This is fine.
Each caller uses the library it was linked with.

## Contributor build

With GNU Make and the Command Line Tools on Mavericks, build the library
and headers offline. Use the ICU4C sources archive for the release in
`UPSTREAM_VERSION`, Mavergreen clang22 (see `components/clang22/version`),
and the Mac OS X 10.9 SDK. Unpack the sources outside the build directories.
Use absolute paths containing only letters, digits, `/`, `.`, `_`, `+` and
`-` for the checkout and inputs.

```sh
export ICU_SRC=/path/to/icu/source
export CLANG22=/usr/local/mavergreen/clang22
export SDK109=/usr/local/mavergreen/sdk10-9/SDKs/MacOSX10.9.sdk
```

1. `make` rebuilds in `obj/` and stages the archive layout under `out/`,
   including `out/lib/libicucore.dylib` and `out/include/unicode/`.
2. `make test` checks that build's symbols, library dependencies and archive
   members, then compiles and runs the smoke test on Mavericks.
3. `make clean` removes the marked `obj/` and `out/` directories. Keep other
   files outside them. A rebuild removes both directories first.

This workflow needs no Shipyard, updater or network connection. Release
packaging and the Shipyard compatibility check remain separate.
