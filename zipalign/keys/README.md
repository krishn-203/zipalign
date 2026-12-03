# Repository signing keys

`krishn-203-public.asc` is the public key supplied by the repository owner:

| field | value |
|---|---|
| fingerprint | `82425C72 1607F0FD CF42FDFC 2B205EB3 6C58B871` |
| key id | `2B205EB36C58B871` |
| algorithm | RSA 3072 (signing) + RSA 3072 (encryption subkey) |
| created | 2026-12-02 |
| expires | 2028-12-01 |
| user id | `Robert Brown <gpg-1534-26782@example.com>` |

## What a public key can and cannot do

A public key **verifies** signatures. It cannot **create** them. Signing needs
the matching private key, and that private key must stay on your machine — never
in this repository, never in a chat, never on the web server.

Because of that, the repository is currently published **unsigned** and the
source line carries `[trusted=yes]`. That works everywhere and is what most
small Termux repositories do.

## Turning signing on

The private key lives in your own GnuPG home (`$HOME/.gnupg`), on the machine
that signs. It is never copied into this repository and never uploaded.

```bash
pkg install gnupg                                   # once, in Termux
bash keys/setup-signing.sh --new "Krishn <you@example.com>"
#   or: --import ~/my-private-key.asc   /   --key <fingerprint>

bash keys/setup-signing.sh --status                 # check what is in use
```

The script builds, signs, verifies, exports the public keyring and rewrites
`install.sh`. By hand the same thing is:

```bash
gpg --list-secret-keys --with-colons | awk -F: '/^fpr/ {print $10; exit}'
make repo SIGN_KEY=<fingerprint>
```

That produces `dists/termux/InRelease`, `Release.gpg` and
`zipalign-archive-keyring.gpg`, and regenerates `install.sh` so it downloads the
keyring into `$PREFIX/etc/apt/trusted.gpg.d/` and drops `[trusted=yes]`.

Two things to check before you publish a signed repo:

1. The fingerprint you sign with must be the key whose public half users will
   trust. If it is not the key in this folder, replace `krishn-203-public.asc`
   with the correct one and update this table.
2. `gpg --verify public/dists/termux/InRelease` must say *Good signature*.

If you ever lose the private key, users cannot verify new `Release` files and
apt will refuse updates. Keep an offline backup, or publish a new key and bump
the keyring in `install.sh`.
