# Bacula Fork Debian Repository
Debian build of the `unnamed` bacula (as its name is a registered trademark) fork.

## Currently supported debian versions:
 * bookworm
 * trixie

Older releases (stretch, buster, bullseye) remain available in the repository
but are no longer built.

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
