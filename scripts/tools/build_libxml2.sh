#!/usr/bin/env bash

set -e -o pipefail

. "$(dirname "$0")/common.sh"


function build_libiconv()
{
	local HOST="$1"

	local src_dir="$CROSS_CLANG_TARGET_SOURCE_DIR"
	local libiconv_tarname="libiconv-${LIBICONV_VER}.tar.gz"

	download_package "$src_dir" \
		"$LIBICONV_URL" "$libiconv_tarname" "$LIBICONV_SHA256" \
		"libiconv ${LIBICONV_VER}"

	name=${libiconv_tarname%%.tar*}
	rm -rf "$name"
	tar -xf "${src_dir}/${libiconv_tarname}"
	rm -rf "libiconv-src"
	mv "$name" "libiconv-src"

	local rootdir=$(pwd)
	pushd libiconv-src

	show_progress_message "Building libiconv ${LIBICONV_VER}"

	./configure --host="$HOST" \
		--prefix="${rootdir}/usr" \
		--enable-static --disable-shared \
		CFLAGS="-fPIC -O2" \
		LDFLAGS="-static"
	make -j$(nproc)
	make install
	popd
	rm -rf "libiconv-src"
}


function build_libxml2()
{
	local HOST="$1"

	build_libiconv "$HOST"

	local src_dir="$CROSS_CLANG_TARGET_SOURCE_DIR"
	local libxml2_tarname="libxml2-${LIBXML2_VER}.tar.xz"

	download_package "$src_dir" \
		"$LIBXML2_URL" "$libxml2_tarname" "$LIBXML2_SHA256" \
		"libxml2 ${LIBXML2_VER}"

	name=${libxml2_tarname%%.tar*}
	rm -rf "$name"
	tar -xf "${src_dir}/${libxml2_tarname}"
	rm -rf "libxml2-src"
	mv "$name" "libxml2-src"

	local rootdir=$(pwd)
	pushd libxml2-src

	show_progress_message "Building libxml2 $LIBXML2_VER"

	./configure --host="$HOST" \
		--prefix="${rootdir}/usr" \
		--enable-static --disable-shared \
		--without-python --without-icu --without-zlib \
		CFLAGS="-fPIC -O2 -I${rootdir}/usr/include" \
		LDFLAGS="-liconv -L${rootdir}/usr/lib"
	make -j$(nproc)
	make install
	popd
	rm -rf "libxml2-src"
}


HOST=$1

if [ -z "$HOST" ]; then
	echo "[ERROR] Host is missing." >&2
	exit 1
fi

if [ ! -d "$CROSS_CLANG_TARGET_SOURCE_DIR" ]; then
	echo "[ERROR] Source directory invalid (${CROSS_CLANG_TARGET_SOURCE_DIR})." >&2
	exit 1
fi

build_libxml2 "$HOST"
