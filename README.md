![GitHub Downloads (all assets, all releases)](https://img.shields.io/github/downloads/dariogriffo/nala-debian/total)
![GitHub Downloads (all assets, latest release)](https://img.shields.io/github/downloads/dariogriffo/nala-debian/latest/total)
![GitHub Release](https://img.shields.io/github/v/release/dariogriffo/nala-debian)
![GitHub Release Date](https://img.shields.io/github/release-date/dariogriffo/nala-debian)

<h1>
   <p align="center">
     <a href="https://www.debian.org/"><img src="https://github.com/dariogriffo/nala-debian/blob/main/debian-logo.png" alt="Debian Logo" width="104"></a>
     <br>nala for Debian
   </p>
</h1>
<p align="center">
 Commandline frontend for the APT package manager.
</p>

# nala for Debian

This repository contains build scripts to produce the _unofficial_ Debian and
Ubuntu packages (.deb) for [nala](https://gitlab.com/volian/nala)
hosted at [deb.griffo.io](https://deb.griffo.io)

Nala is a frontend for the APT package manager. It keeps APT's package
semantics while presenting package operations in a clearer, more inspectable
format before changes are committed: parallel downloads, a transaction
summary before anything changes, `nala fetch` to pick the fastest mirrors,
and a history with undo/redo.

The package is `nala` and so is the command.

**Why this package.** Debian and Ubuntu ship nala, but most releases carry an
old one: Python Nala 0.12.2 in Bookworm, 0.16.0 in Trixie, 0.11/0.15 in
Jammy/Noble. Since 0.17 nala is a Rust rewrite; this repository builds the
latest release for every supported suite. The version (`0.18.6-1~<suite>`)
sorts above the distribution's own nala, so `apt upgrade` replaces it.

**Same layout as Debian's package.** Packaging follows Debian's own nala
(`sources.debian.org/src/nala`): one `nala` package, Section admin, depending
on `apt`, with the same files: `/usr/bin/nala`, `/etc/nala/nala.conf`, the
section 8 man pages, and bash, zsh and fish completions. Translations are
built into the binary. Read `/usr/share/doc/nala/NEWS.Debian.gz` when coming
from Python Nala (0.16 and older): a locally edited `/etc/nala/nala.conf` may
need migrating.

**Network use.** nala has no update check or telemetry. It talks to the
network only for what you ask: package downloads from your APT sources, and
`nala fetch`, which reads the public Debian, Ubuntu or Devuan mirror lists
to rank mirrors.

Currently supported distros are:
- Debian Bookworm (v12), Trixie (v13), Forky (v14), Sid
- Ubuntu Jammy (22.04), Noble (24.04), Questing (25.10), Resolute (26.04), Stonking (26.10)

Each suite gets its own build: nala links the suite's own libapt-pkg
(libapt-pkg6.0 on Bookworm and Jammy, libapt-pkg6.0t64 on Noble,
libapt-pkg7.0 on the rest)
through the rust-apt crate. It is compiled from upstream's tag with Rust
stable and upstream's Cargo.lock, and like Debian's build it links the
suite's libzstd, and its liblzma where that is 5.8 or newer (Trixie, Forky,
Sid, Questing, Resolute, Stonking; the older suites get liblzma built in).

Supported architectures:
- amd64 (x86_64) - All supported distributions
- arm64 (aarch64) - All supported distributions

Upstream publishes no Linux packages outside Debian's archive. Each release
is compiled here natively on amd64 and arm64 runners, one package per suite
and architecture (`nala_<version>-<build>~<suite>_<arch>.deb`), each from
that suite's source package.

This is an unofficial community project to provide a package that's easy to
install on Debian. If you're looking for the nala source code, see
[nala](https://gitlab.com/volian/nala).

## Install/Update

### The Debian way

> ⚠️ **apt access requires a yearly subscription**
> ([deb.griffo.io](https://deb.griffo.io)). To use this tool for free, download
> the .deb files from the [Releases](https://github.com/dariogriffo/nala-debian/releases) page
> and install them manually (see below).

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://deb.griffo.io/EA0F721D231FDD3A0A17B9AC7808B4DD62C41256.asc | sudo gpg --dearmor --yes -o /etc/apt/keyrings/deb.griffo.io.gpg
echo "deb [signed-by=/etc/apt/keyrings/deb.griffo.io.gpg] https://deb.griffo.io/apt $(lsb_release -sc 2>/dev/null) main" | sudo tee /etc/apt/sources.list.d/deb.griffo.io.list
sudo apt update
sudo apt install -y nala
```

### Manual Installation

1. Download the `.deb` for your distribution release and architecture from
   the [Releases](https://github.com/dariogriffo/nala-debian/releases) page
   (`~trixie_amd64`, `~noble_amd64_ubu`...).
2. Install it with apt, so the dependencies are pulled in:

```sh
sudo apt install ./nala_<version>~<suite>_<arch>.deb
```
## Updating

To update to a new version, just follow any of the installation methods above. There's no need to uninstall the old version; it will be updated correctly.

## Building

The build runs in Docker and compiles natively, so build each architecture
on a host of that architecture.

```sh
./build.sh <nala_version> <build_version> [suite...]
# Example: ./build.sh 0.18.6 1            # every suite, this host's architecture
# Example: ./build.sh 0.18.6 1 trixie     # one suite
```

`build_src.sh` creates each suite's source package; `build_debian.sh`
compiles one suite's `.deb` from it, and `test_deb.sh <deb> <suite>` installs it
over the suite's own nala in a clean container and runs a transaction.

## Roadmap

- [x] Produce a .deb package on GitHub Releases
- [x] Set up a debian mirror for easier updates
- [x] Multi-architecture support (amd64, arm64)

## Disclaimer

- This repo is not open for issues related to nala. This repo is only for _unofficial_ Debian packaging.
