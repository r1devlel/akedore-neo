#!/bin/bash
# build_akedore.sh [ksu|nosu] [beryllium|dipper] - build Akedore-NEO 5.4.
# Needs clang/lld (tested: clang 23) and aarch64/arm GNU binutils.
# Output: out-<variant>-<device>/arch/arm64/boot/Image.gz-dtb
set -e
cd "$(dirname "$0")"
V=${1:-ksu}
DEV=${2:-beryllium}
case $V in
ksu)  export KBUILD_BUILD_USER=Akedore-NEO KBUILD_BUILD_HOST=localhost
      CFG="--set-str LOCALVERSION -perf+ -e KSU -e KSU_SUSFS -d KSU_MANUAL_HOOK -d KSU_TRACEPOINT_HOOK
           -d KSU_KPROBES_KSUD -d KSU_HACK_ARM64_BRANCH_LINK -d KSU_TAMPER_SYSCALL_TABLE -d AKEDORE_KSU_NEXT" ;;
nosu) export KBUILD_BUILD_USER=umrsrn KBUILD_BUILD_HOST=akedore
      CFG="-d KSU -d AKEDORE_KSU_NEXT" ;;
*)    echo "usage: $0 [ksu|nosu] [beryllium|dipper]"; exit 1 ;;
esac
case $DEV in
beryllium) DEFCONFIG=beryllium_defconfig ;;
dipper)    DEFCONFIG=dipper_defconfig ;;
*)         echo "usage: $0 [ksu|nosu] [beryllium|dipper]"; exit 1 ;;
esac
O=out-$V-$DEV
# drivers/Kconfig reads KernelSU for both variants
[ -f KernelSU/kernel/Kconfig ] || git submodule update --init
# empty LOCALVERSION + no AUTO: keep the git hash and "+" out of uname
M="make -j$(nproc) O=$O LOCALVERSION= ARCH=arm64 LLVM=1 LLVM_IAS=1 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm
   OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip HOSTCC=gcc HOSTCXX=g++
   CROSS_COMPILE=aarch64-linux-gnu- CROSS_COMPILE_ARM32=arm-linux-gnueabi- KCFLAGS=-Wno-error"
$M "$DEFCONFIG"
scripts/config --file $O/.config -d LOCALVERSION_AUTO -d UAPI_HEADER_TEST -d HEADERS_INSTALL $CFG
$M olddefconfig
$M Image.gz-dtb
ls -la $O/arch/arm64/boot/Image.gz-dtb
