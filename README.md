# clang-cross

This is a simple and lightweight project for making a cross-compilation
toolchain with the Clang compiler, and the GNU or Musl C library.

These [ready-to-use](https://github.com/Matrix3600/clang-cross/releases) toolchains run on:

- Linux x86-64
- Linux ARM64
- Windows x86-64
- Windows ARM64
- macOS ARM64 (Apple Silicon)
- Linux RISC-V,... (on request)

## Supported targets

| Target                         | Kernel  | Clang      | Libc   |
|--------------------------------|:-------:|:----------:|:------:|
| aarch64-unknown-linux-gnu      | 6.1.196 | 23.1.8     | 2.44   |
| aarch64-unknown-linux-musl     | 6.1.196 | 23.1.8     | 1.2.6  |
| arm-unknown-linux-gnueabi      | 6.1.196 | 23.1.8     | 2.44   |
| arm-unknown-linux-gnueabihf    | 6.1.196 | 23.1.8     | 2.44   |
| arm-unknown-linux-musleabi     | 6.1.196 | 23.1.8     | 1.2.6  |
| arm-unknown-linux-musleabihf   | 6.1.196 | 23.1.8     | 1.2.6  |
| armv7-unknown-linux-gnueabi    | 6.1.196 | 23.1.8     | 2.44   |
| armv7-unknown-linux-gnueabihf  | 6.1.196 | 23.1.8     | 2.44   |
| armv7-unknown-linux-musleabi   | 6.1.196 | 23.1.8     | 1.2.6  |
| armv7-unknown-linux-musleabihf | 6.1.196 | 23.1.8     | 1.2.6  |
| i586-unknown-linux-gnu         | 6.1.196 | 23.1.8     | 2.44   |
| i586-unknown-linux-musl        | 6.1.196 | 23.1.8     | 1.2.6  |
| i686-unknown-linux-gnu         | 6.1.196 | 23.1.8     | 2.44   |
| i686-unknown-linux-musl        | 6.1.196 | 23.1.8     | 1.2.6  |
| loongarch32-unknown-linux-gnu  | 7.3.11  | 23.1.8     | 2.44   |
| loongarch64-unknown-linux-gnu  | 6.1.196 | 23.1.8     | 2.44   |
| loongarch64-unknown-linux-musl | 6.1.196 | 23.1.8     | 1.2.6  |
| mips-unknown-linux-gnu         | 6.1.196 | 23.1.8     | 2.44   |
| mips-unknown-linux-gnusf       | 6.1.196 | 23.1.8     | 2.44   |
| mips-unknown-linux-musl        | 6.1.196 | 23.1.8     | 1.2.6  |
| mips-unknown-linux-muslsf      | 6.1.196 | 23.1.8     | 1.2.6  |
| mipsel-unknown-linux-gnu       | 6.1.196 | 23.1.8     | 2.44   |
| mipsel-unknown-linux-gnusf     | 6.1.196 | 23.1.8     | 2.44   |
| mipsel-unknown-linux-musl      | 6.1.196 | 23.1.8     | 1.2.6  |
| mipsel-unknown-linux-muslsf    | 6.1.196 | 23.1.8     | 1.2.6  |
| mips64-unknown-linux-gnu       | 6.1.196 | 23.1.8     | 2.44   |
| mips64-unknown-linux-musl      | 6.1.196 | 23.1.8     | 1.2.6  |
| mips64el-unknown-linux-gnu     | 6.1.196 | 23.1.8     | 2.44   |
| mips64el-unknown-linux-musl    | 6.1.196 | 23.1.8     | 1.2.6  |
| powerpc-unknown-linux-gnu      | 6.1.196 | 23.1.8     | 2.44   |
| powerpc-unknown-linux-musl     | 6.1.196 | 23.1.8     | 1.2.6  |
| powerpcle-unknown-linux-gnu    | 6.1.196 | 23.1.8     | 2.44   |
| powerpcle-unknown-linux-musl   | 6.1.196 | 23.1.8     | 1.2.6  |
| powerpc64-unknown-linux-gnu    | 6.1.196 | 23.1.8     | 2.44   |
| powerpc64-unknown-linux-musl   | 6.1.196 | 23.1.8     | 1.2.6  |
| powerpc64le-unknown-linux-gnu  | 6.1.196 | 23.1.8     | 2.44   |
| powerpc64le-unknown-linux-musl | 6.1.196 | 23.1.8     | 1.2.6  |
| riscv32-unknown-linux-gnu      | 6.1.196 | 23.1.8     | 2.44   |
| riscv32-unknown-linux-musl     | 6.1.196 | 23.1.8     | 1.2.6  |
| riscv64-unknown-linux-gnu      | 6.1.196 | 23.1.8     | 2.44   |
| riscv64-unknown-linux-musl     | 6.1.196 | 23.1.8     | 1.2.6  |
| s390x-ibm-linux-gnu            | 6.1.196 | 23.1.8     | 2.44   |
| s390x-ibm-linux-musl           | 6.1.196 | 23.1.8     | 1.2.6  |
| x86_64-unknown-linux-gnu       | 6.1.196 | 23.1.8     | 2.44   |
| x86_64-unknown-linux-musl      | 6.1.196 | 23.1.8     | 1.2.6  |

## How to use

Download the tarball from the [release page](https://github.com/Matrix3600/clang-cross/releases).
Choose the one that corresponds to the `host` system on which the toolchain will run, and the `target` for which you want to generate executables (from the list above).

The tarball names are `clang-<host>.<target>.tar.xz` for Linux,
or `clang-<host>.<target>.7z` for Windows.

On Linux, extract the tarball to `/opt/x-tools/clang`:
```
sudo mkdir -p /opt/x-tools/clang
sudo tar -xf clang-<host>.<target>.tar.xz -C /opt/x-tools/clang

export PATH="/opt/x-tools/clang/<target>/bin:$PATH"
clang hello.c -o hello
```

On Windows, extract it to `C:\x-tools\clang`:
```
mkdir C:\x-tools\clang
tar -xf clang-<host>.<target>.7z -C C:\x-tools\clang

PATH=C:\x-tools\clang\<target>\bin;%PATH%
clang hello.c -o hello
```

It is not necessary to specify the --sysroot and --target options for clang.

## How to build

To build for your machine's architecture:
```
scripts/make <target>
```
To build for another host architecture:
```
scripts/make_canadian <host> <target>
```
where `<host>` is one of these values:

- "x86_64-linux-gnu" for Linux x86-64
- "aarch64-linux-gnu" for Linux ARM64
- "x86_64-w64-mingw32" for Windows x86-64
- "aarch64-w64-mingw32" for Windows ARM64
- "riscv64-linux-gnu" for Linux RISC-V 64

## License

MIT

## Acknowledgements

We would like to express our gratitude to the following individuals and projects:

- [cross-tools](https://github.com/cross-tools)
- [llvm-mingw](https://github.com/mstorsjo/llvm-mingw)
- [llvm](https://llvm.org)
- [linux](https://kernel.org)
- [glibc](https://www.gnu.org/software/libc)
- [musl-libc](https://musl.libc.org)
