# Bacula Fork Debian Repository
Debian build of the `unnamed` bacula (as its name is a registered trademark) fork.

## Currently supported debian versions:
 * buster
 * bullseye
 * bookworm
 * trixie

Older releases (stretch) remain available in the repository but are no longer
built.

Note: buster builds are capped at bareos 23.x (default `23.1.10`, override via
the `version_tag_buster` workflow input). Bareos 26.x requires a C++20 toolchain
that buster does not provide. Buster is built for amd64 only.

## Legacy versions

Newer bareos file daemons (clients) can connect to older directors/storage
daemons, so usually the newest build works everywhere. If you still need a
matching older version (e.g. bareos 23.x alongside a 23.x server), bookworm and
trixie also get optional legacy builds: dispatch `build full release` with
`version_tag_legacy` set (default `23.1.10`, empty = skip).

Since an apt suite can only hold one version of a package, legacy packages are
published to separate `<flavor>-legacy` suites (`bookworm-legacy`,
`trixie-legacy`). To install from them:

```
echo "deb [signed-by=/usr/share/keyrings/greensec.github.io-bacula-fork.key arch=amd64] https://greensec.github.io/bacula-fork-deb-build/repo $(lsb_release -sc)-legacy main" >> /etc/apt/sources.list.d/bacula-fork-deb-build.list
apt-get update
apt-get install bareos-filedaemon/$(lsb_release -sc)-legacy
```

Without a suite suffix (`pkg/suite`), apt always prefers the newest version,
so `bookworm-legacy` packages never shadow the normal `bookworm` packages.

## How to add this repository:

### Automatically via script
```
wget -O- https://greensec.github.io/bacula-fork-deb-build/add-repository.sh | bash
```

### Manually
```
apt-get install wget lsb-release ca-certificates
wget -O /usr/share/keyrings/greensec.github.io-bacula-fork.key https://greensec.github.io/bacula-fork-deb-build/public.key
echo "deb [signed-by=/usr/share/keyrings/greensec.github.io-bacula-fork.key arch=amd64] https://greensec.github.io/bacula-fork-deb-build/repo $(lsb_release -sc) main" > /etc/apt/sources.list.d/bacula-fork-deb-build.list
```
