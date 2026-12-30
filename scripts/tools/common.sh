#!/usr/bin/env bash

CROSS_GNU_URL="https://github.com/Matrix3600"
CROSS_GNU_VER="20261226"
CROSS_MUSL_URL="https://github.com/Matrix3600"
CROSS_MUSL_VER="20261226"
CROSS_CLANG_URL="https://github.com/Matrix3600"
CROSS_CLANG_VER="20261215"
CROSS_CLANG_RESUME="false"
CROSS_CLANG_LATEST="latest-llvm-builds"

LINUX_VER="6.1.196"
# linux-${LINUX_VER}.tar.xz
LINUX_SHA256="b344a808ebdd09b5fe3395c21f26b11db7579f3d424e2688e49b75d93d202e5c"

MUSL_URL="https://musl.libc.org/releases https://sources.buildroot.net/musl"
MUSL_VER="1.2.6"
# musl-${MUSL_VER}.tar.gz
MUSL_SHA256="d585fd3b613c66151fc3249e8ed44f77020cb5e6c1e635a616d3f9f82460512a"

LIBICONV_URL="https://ftpmirror.gnu.org/libiconv"
LIBICONV_VER="1.19.1"
# libiconv-${LIBICONV_VER}.tar.gz
LIBICONV_SHA256="9a06844846d664d7122161700c10a64480d7c7bcead3091925a785b38c91edab"

LIBXML2_URL="https://download.gnome.org/sources/libxml2/2.15"
LIBXML2_VER="2.15.4"
# libxml2-${LIBXML2_VER}.tar.xz
LIBXML2_SHA256="98087fd181d9070724f3fbc65c7377db03038eb92bd882374daff44940138821"

ZLIB_URL="https://zlib.net"
ZLIB_VER="1.4"
# zlib-${ZLIB_VER}.tar.xz
ZLIB_SHA256="4f11c512053d7bab8d9e9b89bde3575add3e4c50a383b42ef6cb837035fc5a7c"


#
# LLVM build compilers for canadian builds (make_canadian)
#

LLVM_URL="https://github.com/llvm"
LLVM_VER="23.1.8"
# LLVM-${LLVM_VER}-Linux-X64.tar.zst
LLVM_X64_SHA256="d14d3b1a4aa77813d489e79ea27c9dd8f9d560f6be416ece307dffaf8e3a4c0b"
# LLVM-${LLVM_VER}-Linux-ARM64.tar.zst
LLVM_ARM64_SHA256="788ba56506544d98bb5a29e59ac1c80055d879faeb5b1c6c74c199a39ad68f38"

LLVM_MINGW_URL="https://github.com/mstorsjo"
LLVM_MINGW_VER="20261215"
LLVM_MINGW_UBNT_VER="22.04"
# llvm-mingw-${LLVM_MINGW_VER}-ucrt-ubuntu-${LLVM_MINGW_UBNT_VER}-x86_64.tar.xz
LLVM_MINGW_X64_SHA256="7f4e94c4c3a22644d55d161c15c3c0cb4aae2373a83af87e460bb8c0af7058be"
# llvm-mingw-${LLVM_MINGW_VER}-ucrt-ubuntu-${LLVM_MINGW_UBNT_VER}-aarch64.tar.xz
LLVM_MINGW_ARM64_SHA256="8285046ceb5fb848bcdb8db2bdaef075725453b128ab339f8d4498140dd62eb5"


function check_sha256
{
	local filename="$1"
	local sha256="$2"
	local chksum
	chksum="$(sha256sum "$filename")"
	chksum="${chksum%%[[:space:]]*}"

	if [ "$chksum" != "$sha256" ]; then
		echo "[ERROR] Bad sha256 for ${filename}: ${chksum}, expected ${sha256}." >&2
		return 1
	fi
	# echo "[DEBUG] Correct sha256 for ${filename} (${chksum})."
	return 0
}


function check_source_directory
{
	if [ ! -d "$CROSS_CLANG_SOURCE_DIR" ]; then
		echo "[ERROR] Source directory invalid (${$CROSS_CLANG_SOURCE_DIR})." >&2
		return 1
	fi
	return 0
}


function download_package
{
	local dest_dir="$1"
	local mirrors="$2"
	local filename="$3"
	local sha256="$4"
	local display_name="$5"
	local n="5"
	[ "$n" -gt $# ] && n=$#
	shift $n
	if [ ! -f "${dest_dir}/${filename}" ]; then
		if [ "$display_name" != "-" ]; then
			if [ -z "$display_name" ]; then
				display_name=$filename
			fi
			show_progress_message "Downloading ${display_name}"
		fi
		local success=false
		for mirror in $mirrors; do
			echo "From ${mirror}"
			local url="${mirror%/}/${filename}"
			if wget -nv -T 120 --tries=5 -nc -P "$dest_dir" "$url" \
						--progress=dot:binary "$@" && \
					check_sha256 "${dest_dir}/${filename}" "$sha256" ; then
				success=true
				break
			fi
		done
		if ! $success; then
			echo "[ERROR] Unable to download ${filename}" >&2
			return 1
		fi
	fi
}


function finalize_toolchain
{
	local bin_dir="$1"
	local TARGET="$2"
	local SYSROOT="$3"
	local CLANG_ARGS="$4"
	local DEFAULT_TARGET="$5"
	local exe_ext=""
	if [ -f "${bin_dir}/clang.exe" ]; then
		exe_ext=".exe"
	fi

	for n in clang:clang clang++:clang++ cpp:clang-cpp; do
		ln -sf "${n##*:}${exe_ext}" "${bin_dir}/${TARGET}-${n%%:*}${exe_ext}"
		cat > "${bin_dir}/${TARGET}-${n##*:}.cfg" <<-EOF
			--target=${TARGET}
			--sysroot=${SYSROOT}
			${CLANG_ARGS}
		EOF
		if [ "$TARGET" != "$DEFAULT_TARGET" ]; then
			cat > "${bin_dir}/${n##*:}.cfg" <<-EOF
				@${TARGET}-${n##*:}.cfg
			EOF
		fi
	done
	ln -sf "${TARGET}-clang${exe_ext}" "${bin_dir}/${TARGET}-cc${exe_ext}"
	ln -sf "${TARGET}-clang++${exe_ext}" "${bin_dir}/${TARGET}-c++${exe_ext}"
	ln -sf "${TARGET}-clang${exe_ext}" "${bin_dir}/${TARGET}-gcc${exe_ext}"
	ln -sf "${TARGET}-clang++${exe_ext}" "${bin_dir}/${TARGET}-g++${exe_ext}"
	for n in ar:ar c++filt:cxxfilt nm:nm objcopy:objcopy objdump:objdump \
			ranlib:ranlib size:size strings:strings strip:strip; do
		ln -sf "llvm-${n##*:}${exe_ext}" "${bin_dir}/${TARGET}-${n%%:*}${exe_ext}"
	done
}


function get_build_machine_type
{
	if [ "$OS" == "Windows_NT" ]; then
		local system="win"
	else
		local system="linux"
		case $(uname -s) in
			Linux) ;;
			Darwin) system="macos" ;;
			*) echo "uname -s: \"$(uname -s)\"" >&2 ;;
		esac
	fi
	local arch="unknown"
	case $(uname -m) in
		i?86) arch="x86" ;;
		x86_64|amd64) arch="x64" ;;
		aarch64*|arm64|armv8*) arch="arm64" ;;
		*) echo "uname -m: \"$(uname -m)\"" >&2 ;;
	esac
	printf '%s\n' "${system}-${arch}"
}


function get_host_type
{
	local host="$1"

	local host_type
	host_type="$(sed 's/-unknown//g' <<< "$host")"
	case $host_type in
		aarch64-linux-gnu)
			host_type="linux-arm64" ;;
		aarch64-w64-mingw32)
			host_type="win-arm64" ;;
		riscv64-linux-gnu)
			host_type="linux-riscv64" ;;
		x86_64-linux-gnu)
			host_type="linux-x64" ;;
		x86_64-w64-mingw32)
			host_type="win-x64" ;;
	esac
	printf '%s\n' "$host_type"
}


function get_latest_exec_path
{
	local exec_name="$1"

	# Search latest executable in PATH
	local exec_path=""
	IFS=:
	for p in $PATH; do
		unset IFS
		local version=0
		for name in ${p}/${exec_name}*; do
			if [[ -f $name && $name =~ /${exec_name}(|-([0-9]+))$ ]]; then
				echo "$name" >&2
				local v=${BASH_REMATCH[2]}
				if [ -z "$v" ]; then v=1; fi
				if [[ $v -gt $version ]]; then
					exec_path=$name
					version=$v
				fi
			fi
		done
		if [ -n "$exec_path" ]; then break; fi
	done
	unset IFS
	if [ -n "$exec_path" ]; then
		printf '%s\n' "$exec_path"
		echo "Using $exec_path" >&2
	else
		echo "[ERROR] ${exec_name} not found." >&2
		return 1
	fi
}


function get_llvm_version
{
	local root_path="$1"
	if [ -z "$root_path" ]; then root_path="."; fi
	local version_file="${root_path}/llvm/cmake/Modules/LLVMVersion.cmake"
	local major="0"
	local minor="0"
	local patch="0"
	local suffix=""
	while IFS= read -r line <&3
	do
		if [ -n "$line" ]; then
			if [[ $line =~ set\(LLVM_VERSION_MAJOR[[:space:]]([0-9]+)\) ]]; then
				major="${BASH_REMATCH[1]}"
			elif [[ $line =~ set\(LLVM_VERSION_MINOR[[:space:]]([0-9]+)\) ]]; then
				minor="${BASH_REMATCH[1]}"
			elif [[ $line =~ set\(LLVM_VERSION_PATCH[[:space:]]([0-9]+)\) ]]; then
				patch="${BASH_REMATCH[1]}"
			elif [[ $line =~ set\(LLVM_VERSION_SUFFIX[[:space:]]([[:alnum:].-]+)\) ]]; then
				suffix="${BASH_REMATCH[1]}"
			fi
		fi
	done 3< "$version_file"
	printf '%s\n' "${major}.${minor}.${patch}${suffix}"
}


function get_mirrors
{
	local package="$1"
	local version="$2"
	case $package in
	linux)
		case $version in
		[34567].*)
			echo "https://cdn.kernel.org/pub/linux/kernel/v${version%%.*}.x"
			;;
		esac
		;;
	esac
}


function initialize_source_directory
{
	local src_dir="$CROSS_CLANG_SOURCE_DIR"
	if [ -z "$src_dir" ]; then
		src_dir="source-tarballs"
	fi
	set +e
	local source_dir="$(mkdir -p -- "$src_dir" &>/dev/null && \
		cd -- "$src_dir" &>/dev/null && pwd)"
	set -e
	if [ -z "$source_dir" ]; then
		echo "[ERROR] Source directory invalid (${src_dir})." >&2
		return 1
	fi
	export CROSS_CLANG_SOURCE_DIR="$source_dir"
}


function read_target_config
{
	local config_file="$1"
	while IFS= read -r line <&3
	do
		if [ -n "$line" ]; then
			if [[ $line =~ ^[[:space:]]*CLANG_ARGS=\"(.*)\"[[:space:]]*$ ]]; then
				printf '%s\n' "${BASH_REMATCH[1]}"
			fi
		fi
	done 3< "$config_file"
}


function show_progress_message
{
	echo
	echo "***"
	echo "*** $1"
	echo "***"
	echo
}
