# zipalign for Termux

A small APT repository that gives Termux on Android a prebuilt `zipalign` — the
APK alignment tool from the Android SDK — for **arm64-v8a**, **armeabi-v7a**,
**x86** and **x86_64**.

```bash
curl -fsSL https://krishn-203.github.io/zipalign/install.sh | bash
pkg install zipalign
```

```bash
apt remove zipalign
```

No Android SDK, no compiler, no root. The installer prints three lines, checks
your architecture, and refuses to run if the repository files were changed.

---

## The two things in this repository

```
install.sh        the only script you run
remove.sh         clean uninstall
index.html        the website
zipalign/         everything else, in one folder
```

Everything that is not the three files above lives inside `zipalign/`:

```
zipalign/
├── dists/termux/…            apt repository: Packages, Release, .deb files
├── SHA256SUMS                checksums of every published file
├── binaries/                 shipped binaries, one folder per architecture
├── build/                    build scripts, compat headers, verify-live.sh
├── packaging/                control template, maintainer scripts, templates
├── keys/                     public key + signing helper
├── config.sh                 version, URLs, owner, credits
├── Makefile
├── README.md  LICENSE  NOTICE
```

---

## Install

```bash
# 1. add the repository and install
curl -fsSL https://krishn-203.github.io/zipalign/install.sh | bash

# 2. that is it — it already ran pkg install for you
zipalign -c -v 4 your-app.apk
```

Repository only, no install:

```bash
curl -fsSL https://krishn-203.github.io/zipalign/install.sh | bash -s -- --repo-only
pkg install zipalign
```

Output is a block-letter banner, then three animated lines:

```
  █████ █████ ████   ███  █     █████  ████ █   █
     ██   █   █  █  █   █ █       █   █     ██  █
    ██    █   ████  █████ █       █   █  ██ █ █ █
   ██     █   █     █   █ █       █   █   █ █  ██
  █████ █████ █     █   █ █████ █████  ███  █   █
  termux · android apk alignment · v1.0.0

  ✓ updating package lists
  ✓ installing zipalign
  ✓ zipalign ready
```

No second command is needed — the installer adds the repository, runs
`apt-get update` and installs the package in one go.

## Remove

```bash
apt remove zipalign                                        # the package
curl -fsSL https://krishn-203.github.io/zipalign/remove.sh | bash   # the repository entry
```

`apt remove` runs `prerm`/`postrm`, which delete the `$PREFIX/bin/zipalign`
symlink (only if it is ours) and the empty `$PREFIX/opt/zipalign` directory.

---

## Tamper protection

`install.sh` contains the SHA-256 of the `Release` file it expects:

```bash
RELEASE_SHA256="52e7b9d6…"
```

Before touching apt it downloads `Release`, hashes it, and compares. If the
published files were edited, replaced or only half uploaded, it stops:

```
  x integrity check failed - the repository files do not match this installer.
     expected: 427ea80d…
     received: 21c135d1…
     Nothing was installed.
```

From there apt does the rest of the chain: `Release` lists the SHA-256 of every
`Packages` file, and `Packages` lists the SHA-256 of every `.deb`. So a modified
package cannot be installed silently.

`zipalign/SHA256SUMS` lets a person verify a manual download by hand:

```bash
cd zipalign && sha256sum -c SHA256SUMS
```

For real cryptographic proof rather than a pinned hash, sign the repository —
see `zipalign/keys/README.md`.

**What this does not do:** it cannot stop someone reading the source, because
this is a public repository and a package you cannot inspect is a package nobody
should install. It stops them *changing* what you install.

---

## Usage

```bash
zipalign -f -v 4 app-unsigned.apk app-aligned.apk   # align
zipalign -c -v 4 app-release.apk                    # check
zipalign -f -p -v 4 in.apk out.apk                  # page-align shared libs
zipalign -f -z 4 in.apk out.apk                     # recompress with zopfli
```

Run `zipalign` **before** `apksigner`. This build has `-f -c -p -v -z`; the newer
`-P <bytes>` flag is not in it.

---

## Architectures

| Termux / dpkg | Android ABI |
|---|---|
| `aarch64` | arm64-v8a |
| `arm` | armeabi-v7a |
| `i686` | x86 |
| `x86_64` | x86_64 |

---

## Build

```bash
cd zipalign
make            # packages + repository files + install.sh/remove.sh/index.html
make check      # verify packages, hashes, the pinned Release, SHA256SUMS
```

`make` is a thin wrapper; by hand:

```bash
bash zipalign/build/make-deb.sh
bash zipalign/build/gen-repo.sh
bash zipalign/build/check.sh
```

Each `.deb` puts the binary at
`/data/data/com.termux/files/usr/opt/zipalign/bin/zipalign`, then `postinst`
adds a `$PREFIX/bin/zipalign` symlink only if that name is free — Termux's own
`aapt` package ships a `zipalign` there, and the two must not fight.

### Build zipalign from source (optional)

```bash
export ANDROID_NDK_HOME=$HOME/android-ndk-r27c
cd zipalign
make source                        # fetch AOSP sources + build 4 ABIs
BIN_DIR=build/bin make debs        # package your own build
```

The AOSP sources are unmodified; `build/compat/` only supplies the few
`android-base/*`, `utils/*` and `log/log.h` headers the NDK does not ship.
Those binaries link against `libz`, so their packages declare `Depends: zlib`
automatically.

---

## Publish

GitHub Pages, one branch, folder **root**:

```
Settings → Pages → Deploy from a branch → main → / (root) → Save
```

Then:

```bash
bash zipalign/build/verify-live.sh
```

It downloads everything over HTTP the way a phone does and checks the script,
the pinned hash, the website, every `Packages` index and every `.deb` checksum.

---

## Website

`index.html` is generated from `zipalign/packaging/index.html.in` — one
self-contained file, no framework:

- boot sequence, matrix rain, glitch title, typing terminal, scroll progress;
- a copy button on every command and URL;
- stroke-only SVG icons, transparent, inheriting the theme colour;
- architecture table, live demo, credits, privacy and disclaimer;
- responsive to 390 px, respects `prefers-reduced-motion`;
- **no external requests at all** — no fonts, no CDNs, no analytics, no cookies.

Owner, GitHub handle, Instagram handle and the two credit handles come from
`zipalign/config.sh`.

---

## Credits and licence

| | |
|---|---|
| Owner, maintainer | **Hari Jadhav** — [github.com/krishn-203](https://github.com/krishn-203) |
| Instagram | [@_.krishn._09](https://instagram.com/_.krishn._09) |
| Special thanks | **@krishn-145** and **@kalidrod** |
| `zipalign` source | The Android Open Source Project, Apache-2.0 |
| Shipped binaries | [rendiix/termux-zipalign](https://github.com/rendiix/termux-zipalign), Apache-2.0 — see `NOTICE` |
| Packaging, tooling, website | this project, Apache-2.0 — see `LICENSE` |

No personal email address appears anywhere in this repository, the package
metadata or the website. The `Maintainer:` field uses a GitHub noreply address.

Unofficial redistribution. Not affiliated with, endorsed by or supported by
Google, the Android Open Source Project or the Termux project. Provided as is,
without warranty; use at your own risk.

---

## Verified

| Check | Result |
|---|---|
| `zipalign` runs, aligns a test APK, `-c -v 4` verifies it | passed |
| Four `.deb`, correct Package/Version/Architecture | passed |
| `postinst` symlink, `aapt` coexistence, `prerm`, `postrm` | passed |
| Real `apt-get update` + `apt-get download` (an actual 280 kB fetch) | passed, sha256 matches |
| Installer refuses a tampered `Release` | passed — nothing installed |
| `install.sh` auto-detects `/`, `/docs`, `/public` hosting | passed |
| Website rendered at 1280 px and 390 px, zero external requests | passed |
| Fresh unzip → build → check | passed |
| ARM binaries executed on a device | **not tested** — no device here |
