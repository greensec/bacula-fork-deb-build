#!/bin/bash
set -e

if [[ -z "${VERSION_TAG}" ]]; then
    echo "Parameter VERSION_TAG missing!"
fi

if [[ -z "${DEB_FLAVOR}" ]]; then
    echo "Parameter DEB_FLAVOR missing!"
fi

SCRIPT=$(readlink -f "$0")
SCRIPTDIR=$(dirname "${SCRIPT}")
WORKDIR="${PWD}"

git config --global advice.detachedHead false

# Display tools version
cmake --version | head -n 1

# Enable ccache
# export PATH="/usr/lib/ccache:${PATH}"
# export CCACHE_DIR="${WORKDIR}/cache/ccache"

# Checkout handbreak
cd "${WORKDIR}"
if [[ -d bareos ]]; then
  cd bareos
  git clean -xdf
  git checkout -- .
  git fetch -t
  git checkout master
  git pull --ff-only
  cd ..
else
  git clone --branch master https://github.com/bareos/bareos
fi

cd bareos
echo "Checkout from tag: ${VERSION_TAG}"
git checkout "Release/${VERSION_TAG}"
COMMIT_HASH=$(git log -n 1 --pretty=format:'%h' --abbrev=8)

# create original source tar file - just for dpkg-buildpackage compatibility
git archive master | bzip2 > ../bareos_${VERSION_TAG}.orig.tar.bz2
(
  echo "bareos (${VERSION_TAG}-${DEB_FLAVOR}) unstable; urgency=high"
  echo ""
  echo "  * upstream release"
  echo ""
  echo " -- Stefan Meinecke <meinecke@greensec.de>  $(date '+%a, %d %b %Y %H:%M:%S %z')"
  echo ""
) > debian/changelog

if [ -d "${SCRIPTDIR}/patches.${DEB_FLAVOR}" ]; then
  mkdir -p debian/patches
  cp -va "${SCRIPTDIR}/patches.${DEB_FLAVOR}/." debian/patches/
  QUILT_PATCHES=debian/patches quilt push -a || echo "WARNING: patches for ${DEB_FLAVOR} did not apply cleanly"
fi

{
  echo ""
  echo "override_dh_auto_build:"
  # CPM-fetched xxHash enables x86 dispatch mode based on the HOST cpu, which
  # breaks cross builds - disable dispatch when not building for amd64
  if [ "${DEB_HOST_ARCH}" != "amd64" ] && [ "${DEB_HOST_ARCH}" != "x86_64" ]; then
    printf '\tsed -i "s/DEFINED DISPATCH/DEFINED DISPATCH_OFF/" cmake-build/_deps/xxhash-src/cmake_unofficial/CMakeLists.txt 2>/dev/null || true\n'
  fi
  printf '\tdh_auto_build\n'
  # git checkouts lack the prebuilt webui-vue dist that release tarballs
  # ship - build it during dh build (requires npm in PATH)
  if [ -d webui-vue ]; then
    printf '\tcmake --build cmake-build --target bareos-webui-vue-build\n'
  fi
} >> debian/rules

if [ -d webui-vue ]; then
  # the vue build fails whenever npm audit reports an advisory - do not gate
  # the package build on it
  sed -i 's/DEPENDS "${WEBUI_VUE_AUDIT_STAMP}"/DEPENDS "${WEBUI_VUE_NPM_CI_STAMP}"/' webui-vue/CMakeLists.txt
fi

# newer debhelper injects FETCHCONTENT_FULLY_DISCONNECTED=ON, but bareos
# fetches CPM dependencies that no distro package can satisfy (e.g. utf8cpp
# >= 4.2.1) - allow fetching, our builds always have network access
sed -i 's/dh_auto_configure -- /dh_auto_configure -- -DFETCHCONTENT_FULLY_DISCONNECTED=OFF /' debian/rules

# cross builds need to execute target-arch binaries (:arm64 package postinst
# scripts, cmake probing the target python interpreter) - enable the qemu
# binfmt handler; the container runs --privileged so binfmt_misc is writable
if [ "${DEB_HOST_ARCH}" != "$(dpkg --print-architecture)" ]; then
  QEMU_ARCH="${DEB_HOST_ARCH}"
  [ "${QEMU_ARCH}" = "arm64" ] && QEMU_ARCH="aarch64"
  mount -t binfmt_misc binfmt_misc /proc/sys/fs/binfmt_misc 2>/dev/null || true
  if [ -f "/usr/lib/binfmt.d/qemu-${QEMU_ARCH}.conf" ]; then
    # bookworm and newer register via binfmt.d specs (normally applied by
    # systemd-binfmt.service, which does not run in containers)
    grep -h '^:' "/usr/lib/binfmt.d/qemu-${QEMU_ARCH}.conf" > /proc/sys/fs/binfmt_misc/register || true
  elif command -v update-binfmts >/dev/null; then
    update-binfmts --enable "qemu-${QEMU_ARCH}" || true
  fi
fi

# install build dependencies for distributions where the bareos apt repo no
# longer exists - resolved from this tag's debian/control via a minimal dsc
if [ -n "${BAREOS_DSC_BUILD_DEPS}" ]; then
  apt-get update
  {
    echo "Format: 3.0 (quilt)"
    echo "Source: bareos"
    echo "Binary: bareos"
    echo "Architecture: any"
    echo "Version: ${VERSION_TAG}"
    echo "Maintainer: bacula-fork-deb-build <nobody@localhost>"
    awk '/^Build-Depends:/{p=1; print; next} /^[^ \t]/{p=0} p' debian/control
    echo "Files:"
    echo ""
  } > ../bareos-build-deps.dsc
  BUILD_DEP_ARGS=""
  if [ "${DEB_HOST_ARCH}" != "$(dpkg --print-architecture)" ]; then
    BUILD_DEP_ARGS="-a ${DEB_HOST_ARCH}"
  fi
  apt-get build-dep -y --no-install-recommends -o "APT::Build-Profiles=${DEB_FLAVOR}" ${BUILD_DEP_ARGS} ../bareos-build-deps.dsc
fi

CONFIG_SITE="/etc/dpkg-cross/cross-config.$DEB_HOST_ARCH" DEB_BUILD_OPTIONS="noautodbgsym nocheck nodocs" dpkg-buildpackage -j$(nproc) -d -us -b --host-arch=$DEB_HOST_ARCH
cd ..
rm -vf *-dbg*.deb
# _all packages are arch-independent; parallel arch builds produce same-version
# debs with different content that reprepro refuses to include twice - only
# ship them from the amd64 leg (always present in the build matrix)
if [ "${DEB_HOST_ARCH}" != "amd64" ]; then
  rm -vf *_all.deb
fi
