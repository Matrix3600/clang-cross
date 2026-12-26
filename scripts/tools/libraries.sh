#!/usr/bin/env bash

LB_INCLUDE_DIR=$(realpath -- "${BASH_SOURCE[0]}")
LB_INCLUDE_DIR=${LB_INCLUDE_DIR%/*}
. "${LB_INCLUDE_DIR}/common.sh"

IS_ZLIB_BUILT="false"
IS_LIBICONV_BUILT="false"
IS_LIBXML2_BUILT="false"


function build_libiconv
{
	local HOST="$1"

	check_source_directory

	case $USE_LIBICONV in
		shared|static) $IS_LIBICONV_BUILT && return 0;;
		*) return 0;;
	esac

	local src_dir="$CROSS_CLANG_SOURCE_DIR"
	local libiconv_tarname="libiconv-${LIBICONV_VER}.tar.gz"

	download_package "$src_dir" \
		"$LIBICONV_URL" "$libiconv_tarname" "$LIBICONV_SHA256" \
		"libiconv ${LIBICONV_VER}"

	name=${libiconv_tarname%%.tar*}
	rm -rf "$name"
	tar -xf "${src_dir}/${libiconv_tarname}"
	rm -rf "libiconv-src"
	mv "$name" "libiconv-src"

	local libdir=$(pwd)
	pushd libiconv-src

	local host_prefix=${HOST:+${HOST}-}
	local options=()
	case $USE_LIBICONV in
		shared) options+=(--enable-shared --disable-static);;
		static) options+=(--enable-static --disable-shared);;
	esac

	show_progress_message "Building libiconv ${LIBICONV_VER}"

	./configure --host="$HOST" \
		--prefix="${libdir}/usr" \
		"${options[@]}" \
		CC="${host_prefix}clang" \
		CFLAGS="-O2 -fPIC"
	make -j$(nproc)
	make install

	IS_LIBICONV_BUILT="true"
	popd
	rm -rf "libiconv-src"
}


function build_libxml2
{
	local HOST="$1"

	check_source_directory

	case $USE_LIBXML2 in
		shared|static) $IS_LIBXML2_BUILT && return 0;;
		*) return 0;;
	esac
	build_zlib "$HOST"
	build_libiconv "$HOST"

	local src_dir="$CROSS_CLANG_SOURCE_DIR"
	local libxml2_tarname="libxml2-${LIBXML2_VER}.tar.xz"

	download_package "$src_dir" \
		"$LIBXML2_URL" "$libxml2_tarname" "$LIBXML2_SHA256" \
		"libxml2 ${LIBXML2_VER}"

	name=${libxml2_tarname%%.tar*}
	rm -rf "$name"
	tar -xf "${src_dir}/${libxml2_tarname}"
	rm -rf "libxml2-src"
	mv "$name" "libxml2-src"

	local libdir=$(pwd)
	pushd libxml2-src

	local host_prefix=${HOST:+${HOST}-}
	local options=()
	case $USE_LIBXML2 in
		shared) options+=(--enable-shared --disable-static);;
		static) options+=(--enable-static --disable-shared);;
	esac
	case $USE_LIBICONV in
		shared|static) options+=(--with-iconv="${libdir}/usr");;
		*) options+=(--without-iconv);;
	esac
	case $USE_ZLIB in
		shared|static) options+=(--with-zlib="${libdir}/usr");;
		*) options+=(--without-zlib);;
	esac

	show_progress_message "Building libxml2 $LIBXML2_VER"

	./configure --host="$HOST" \
		--prefix="${libdir}/usr" \
		--without-python --without-icu \
		"${options[@]}" \
		CC="${host_prefix}clang" \
		CFLAGS="-fPIC -O2"
	make -j$(nproc)
	make install

	export PKG_CONFIG_PATH="${libdir}/usr/lib/pkgconfig"
	IS_LIBXML2_BUILT="true"
	popd
	rm -rf "libxml2-src"
}


function build_zlib
{
	local HOST="$1"

	check_source_directory

	case $USE_ZLIB in
		shared|static) $IS_ZLIB_BUILT && return 0;;
		*) return 0;;
	esac

	local host_prefix=${HOST:+${HOST}-}
	local src_dir="$CROSS_CLANG_SOURCE_DIR"
	local zlib_tarname="zlib-${ZLIB_VER}.tar.xz"

	download_package "$src_dir" \
		"$ZLIB_URL" "$zlib_tarname" "$ZLIB_SHA256" \
		"zlib ${ZLIB_VER}"

	name=${zlib_tarname%%.tar*}
	rm -rf "$name"
	tar -xf "${src_dir}/${zlib_tarname}"
	rm -rf "zlib-src"
	mv "$name" "zlib-src"

	local libdir=$(pwd)
	pushd zlib-src

	local options=()
	case $USE_ZLIB in
		shared) ;;
		static) options+=(--static);;
	esac

	show_progress_message "Building zlib ${ZLIB_VER}"

	CHOST="$HOST" CC="${host_prefix}clang" \
	./configure \
		--prefix="${libdir}/usr" \
		"${options[@]}"
	make -j$(nproc)
	make install

	if [ "$USE_ZLIB" != static ]; then
		rm -f "${libdir}/usr/lib/libz.a"
	fi

	export PKG_CONFIG_PATH="${libdir}/usr/lib/pkgconfig"
	IS_ZLIB_BUILT="true"
	popd
	rm -rf "zlib-src"
}
