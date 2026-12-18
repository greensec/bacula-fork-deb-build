FROM debian:bookworm-slim

ADD assets/dpkg_nodoc /etc/dpkg/dpkg.cfg.d/90_nodoc
ADD assets/dpkg_nolocale /etc/dpkg/dpkg.cfg.d/90_nolocale
ADD assets/apt_nocache /etc/apt/apt.conf.d/90_nocache
ADD assets/apt_mindeps /etc/apt/apt.conf.d/90_mindeps

ARG DEBIAN_FRONTEND=noninteractive

# default dependencies
RUN	set -e \
    && dpkg --add-architecture arm64 \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends wget ca-certificates gnupg quilt distcc dpkg-cross qemu-user-static binfmt-support \
        gcc-aarch64-linux-gnu binutils-aarch64-linux-gnu libc6-dev-arm64-cross g++-aarch64-linux-gnu \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /tmp/* /var/tmp/* /var/log/*

# install package deps
RUN set -e \
    && echo "deb-src http://deb.debian.org/debian bookworm main" >/etc/apt/sources.list.d/bookworm-source.list \
    && echo "deb http://http.debian.net/debian bookworm-backports main" >/etc/apt/sources.list.d/bookworm-backports.list \
    && wget -O- http://download.bareos.org/current/Debian_12/add_bareos_repositories.sh | bash \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y git git-buildpackage cmake postgresql libtirpc-dev:arm64 \
    && DEBIAN_FRONTEND=noninteractive apt-get build-dep -y --host-architecture arm64 bareos \
    && DEBIAN_FRONTEND=noninteractive apt-get build-dep -y --host-architecture arm64 python-bareos \
    && rm -rf /var/lib/apt/lists/* \
    && rm -rf /tmp/* /var/tmp/* /var/log/*

# bareos-webui-vue requires node >= 22.12 at build time
RUN	set -e \
    && wget -qO node.tar.gz https://nodejs.org/dist/v26.15.1/node-v26.15.1-linux-x64.tar.gz \
    && echo "1866b4e5a0116e006cdffd40c32980429760613406df18fa5e8900efd0a662cd  node.tar.gz" | sha256sum -c - \
    && tar -xzf node.tar.gz -C /usr/local --strip-components=1 \
    && rm -f node.tar.gz
