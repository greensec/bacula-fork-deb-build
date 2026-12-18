FROM debian:buster-slim

ADD assets/dpkg_nodoc /etc/dpkg/dpkg.cfg.d/90_nodoc
ADD assets/dpkg_nolocale /etc/dpkg/dpkg.cfg.d/90_nolocale
ADD assets/apt_nocache /etc/apt/apt.conf.d/90_nocache
ADD assets/apt_mindeps /etc/apt/apt.conf.d/90_mindeps

ARG DEBIAN_FRONTEND=noninteractive

# buster is archived - use archive.debian.org
RUN	set -e \
    && printf "deb http://archive.debian.org/debian buster main contrib non-free\ndeb http://archive.debian.org/debian buster-backports main contrib non-free\ndeb http://archive.debian.org/debian-security buster/updates main contrib non-free\n" > /etc/apt/sources.list \
    && dpkg --add-architecture arm64 \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends wget ca-certificates gnupg quilt distcc dpkg-cross qemu-user-static binfmt-support git git-buildpackage postgresql libtirpc-dev:arm64 \
        gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu libc6-dev-arm64-cross g++-aarch64-linux-gnu \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y -t buster-backports cmake \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /tmp/* /var/tmp/* /var/log/*

# current bareos requires cmake >= 3.22, buster only ships 3.18 via backports
RUN	set -e \
    && wget -qO cmake.tar.gz https://github.com/Kitware/CMake/releases/download/v3.31.12/cmake-3.31.12-linux-x86_64.tar.gz \
    && echo "0dc2e9a6860f06bf10bd8fadc03e35d9eeb4df46e33763a7e480e987758f385c  cmake.tar.gz" | sha256sum -c - \
    && tar -xzf cmake.tar.gz -C /usr/local --strip-components=1 \
    && rm -f cmake.tar.gz

# bareos-webui-vue requires node >= 22.12 at build time
RUN	set -e \
    && wget -qO node.tar.gz https://nodejs.org/dist/v26.15.1/node-v26.15.1-linux-x64.tar.gz \
    && echo "1866b4e5a0116e006cdffd40c32980429760613406df18fa5e8900efd0a662cd  node.tar.gz" | sha256sum -c - \
    && tar -xzf node.tar.gz -C /usr/local --strip-components=1 \
    && rm -f node.tar.gz

# the upstream apt repo for Debian_10 was removed - build deps are installed
# per build from the checked out debian/control (see scripts/build.sh)
ENV BAREOS_DSC_BUILD_DEPS=1
