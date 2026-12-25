#!/usr/bin/env bash

# This script requires a case-sensitive file system.
# Otherwise some header files will be lost in the sysroot include folder.

BT_INCLUDE_DIR=$(realpath -- "${BASH_SOURCE[0]}")
BT_INCLUDE_DIR=${BT_INCLUDE_DIR%/*}
. "${BT_INCLUDE_DIR}/common.sh"
. "${BT_INCLUDE_DIR}/build_compiler_rt.sh"
. "${BT_INCLUDE_DIR}/build_headers.sh"
. "${BT_INCLUDE_DIR}/build_musl.sh"


function build_target
{
	local TARGET="$1"
	local LLVM_PATH="$2"
	local DEFAULT_TARGET="$3"

	if [ -z "$TARGET" ]; then
		echo "[ERROR] Target is missing." >&2
		return 1
	fi

	local system
	system="$(get_build_machine_type)"
	system=${system%%-*}

	sudo chown -R $(id -u):$(id -g) clang-cross

	# Use Clang runtime (compiler-rt) instead of GCC runtime (libgcc_s)
	# https://clang.llvm.org/docs/Toolchain.html#compiler-runtime
	local use_compiler_rt
	case $TARGET in
		arm-*linux-musleabi*|powerpcle-*linux-musl)
			use_compiler_rt=false ;;  # Not supported
		*-gnu*) use_compiler_rt=false ;;  # Incompatible with GNU libc
		*) use_compiler_rt=true ;;
	esac

	# Install the GNU standard C++ library, only if needed
	local install_libstdcxx
	case $TARGET in
		*-musl*) install_libstdcxx=false ;;
		*) install_libstdcxx=true ;;
	esac

	# Build musl
	local build_musl
	case $TARGET in
		*-musl*) build_musl=true ;;
		*) build_musl=false ;;
	esac

	# Download the GNU libraries/headers if needed
	if $install_libstdcxx || ! $use_compiler_rt; then
		sudo rm -rf ${TARGET}
		if [ -f "../${TARGET}.tar.xz" ]; then
			tar -xf "../${TARGET}.tar.xz"
		else
			show_progress_message "Downloading GNU libraries"

			local name="linux-x64_${TARGET}.tar.xz"
			local url=""
			case $TARGET in
			*-gnu*)
				url="${CROSS_GNU_URL}/gnu-cross/releases/download/x64-${CROSS_GNU_VER}/${name}"
				;;
			*-musl*)
				url="${CROSS_MUSL_URL}/musl-cross/releases/download/x64-${CROSS_MUSL_VER}/${name}"
				;;
			*)
				echo "[ERROR] Target not supported (${TARGET})." >&2
				return 1
				;;
			esac
			wget -O - -nv -T 120 --tries=20 "$url" | tar xJ
		fi
		find ${TARGET} -exec chmod a+w {} \;

		cp -a ${TARGET}/lib/gcc clang-cross/lib/
		rm -rf clang-cross/lib/gcc/${TARGET}/*/{include*,install-tools,plugin}
		if $install_libstdcxx; then
			cp -a ${TARGET}/include clang-cross/
			cp -a ${TARGET}/${TARGET} clang-cross/
			rm -rf clang-cross/${TARGET}/{bin,debug-root,lib}
		fi
	fi

	if $build_musl; then
		rm -rf "clang-cross/${TARGET}/sysroot/usr/include"
		build_headers "$TARGET"
		build_musl "$TARGET" "$LLVM_PATH" $use_compiler_rt headers
	fi

	local CLANG_ARGS
	CLANG_ARGS="$(read_target_config "../targets/${TARGET}/config")"
	echo
	echo "Target configuration: \"${CLANG_ARGS}\""
	echo

	if $use_compiler_rt; then
		build_compiler_rt "$TARGET" "$LLVM_PATH"
		CLANG_ARGS="--rtlib=compiler-rt
	${CLANG_ARGS}"
	fi

	if $build_musl; then
		rm -rf "clang-cross/${TARGET}/sysroot/usr/lib"
		build_musl "$TARGET" "$LLVM_PATH" $use_compiler_rt
	fi

	show_progress_message "Finalizing toolchain"

	finalize_toolchain "clang-cross/bin" "$TARGET" \
		"<CFGDIR>/../${TARGET}/sysroot" "$CLANG_ARGS" "$DEFAULT_TARGET"

	find clang-cross -exec chmod a-w {} \;
}
