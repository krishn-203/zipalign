#!/usr/bin/env python3
"""
Build the published repository.

Layout produced (site root = the folder above this project folder):

    install.sh            <- what users run
    remove.sh             <- how they clean up
    index.html            <- the website
    zipalign/             <- this folder
        dists/termux/...  <- apt repository (Packages, Release, .deb)
        SHA256SUMS        <- checksums of every published file
        ... sources, binaries, build scripts ...

Only standard library + dpkg-deb (and gpg when signing).
"""

import argparse
import gzip
import hashlib
import shutil
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

ARCHES = ["aarch64", "arm", "i686", "x86_64"]
HASHES = ["md5", "sha1", "sha256", "sha512"]
# Field names as dpkg-scanpackages writes them.
FIELD_NAMES = {"md5": "MD5sum", "sha1": "SHA1", "sha256": "SHA256", "sha512": "SHA512"}


def hash_file(path, algo):
    h = hashlib.new(algo)
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1024 * 256), b""):
            h.update(chunk)
    return h.hexdigest()


def read_control(deb):
    out = subprocess.run(["dpkg-deb", "-f", str(deb)], check=True, capture_output=True, text=True)
    return out.stdout.strip("\n")


def field(control, name):
    prefix = name + ":"
    for line in control.splitlines():
        if line.startswith(prefix):
            return line[len(prefix):].strip()
    raise SystemExit("error: no %s field in control block:\n%s" % (name, control))


def packages_entry(deb, rel_path):
    control = read_control(deb)
    lines = [control, "Filename: " + rel_path, "Size: %d" % deb.stat().st_size]
    for algo in HASHES:
        lines.append("%s: %s" % (FIELD_NAMES[algo], hash_file(deb, algo)))
    return "\n".join(lines) + "\n"


def write_release(dist_dir, suite, component, origin, arches, files):
    lines = [
        "Origin: " + origin,
        "Label: " + origin,
        "Suite: " + suite,
        "Codename: " + suite,
        "Version: 1.0",
        "Architectures: " + " ".join(arches),
        "Components: " + component,
        "Description: zipalign packages for Termux on Android",
        "Date: " + datetime.now(timezone.utc).strftime("%a, %d %b %Y %H:%M:%S UTC"),
    ]
    for algo, label in (("md5", "MD5Sum"), ("sha256", "SHA256")):
        lines.append(label + ":")
        for rel, path in files:
            lines.append(" %s %16d %s" % (hash_file(path, algo), path.stat().st_size, rel))
    release = dist_dir / "Release"
    release.write_text("\n".join(lines) + "\n")
    return release


def sign_release(release, key_id, site_dir):
    for extra in ("InRelease", "Release.gpg"):
        target = release.parent / extra
        if target.exists():
            target.unlink()
    subprocess.run(
        ["gpg", "--batch", "--yes", "--pinentry-mode", "loopback",
         "--local-user", key_id, "--digest-algo", "SHA256",
         "--clearsign", "--output", str(release.parent / "InRelease"), str(release)],
        check=True,
    )
    subprocess.run(
        ["gpg", "--batch", "--yes", "--pinentry-mode", "loopback",
         "--local-user", key_id, "--digest-algo", "SHA256",
         "--armor", "--detach-sign", "--output", str(release.parent / "Release.gpg"), str(release)],
        check=True,
    )
    out = subprocess.run(["gpg", "--batch", "--yes", "--export", key_id],
                         check=True, capture_output=True)
    (site_dir / "zipalign-archive-keyring.gpg").write_bytes(out.stdout)


def render(template, values):
    text = template.read_text()
    for key, value in values.items():
        text = text.replace(key, value)
    return text


def main():
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--debs", required=True, help="directory holding .deb files")
    ap.add_argument("--out", required=True, help="payload directory (this project folder)")
    ap.add_argument("--site-dir", required=True, help="where install.sh, remove.sh, index.html go")
    ap.add_argument("--templates", required=True, help="directory with the .in templates")
    ap.add_argument("--base-url", required=True, help="public URL of the site root")
    ap.add_argument("--origin", default="zipalign-termux")
    ap.add_argument("--suite", default="termux")
    ap.add_argument("--component", default="zipalign")
    ap.add_argument("--sign", default="", help="GPG key id or fingerprint; empty = unsigned")
    ap.add_argument("--owner", default="Hari Jadhav")
    ap.add_argument("--github", default="krishn-203")
    ap.add_argument("--instagram", default="_.krishn._09")
    ap.add_argument("--credit1", default="@krishn-145")
    ap.add_argument("--credit2", default="@kalidrod")
    args = ap.parse_args()

    debs_dir = Path(args.debs).resolve()
    out_dir = Path(args.out).resolve()
    site_dir = Path(args.site_dir).resolve()
    tpl_dir = Path(args.templates).resolve()
    base_url = args.base_url.rstrip("/")
    repo_name = out_dir.name
    apt_base = base_url + "/" + repo_name

    debs = sorted(debs_dir.glob("*.deb"))
    if not debs:
        raise SystemExit("error: no .deb files in %s" % debs_dir)

    dist_dir = out_dir / "dists" / args.suite
    # Clean only what this script owns - never the source folder itself.
    if dist_dir.exists():
        shutil.rmtree(dist_dir)
    dist_dir.mkdir(parents=True)

    by_arch = {}
    for deb in debs:
        arch = field(read_control(deb), "Architecture")
        if arch not in ARCHES:
            raise SystemExit("error: unsupported Architecture '%s' in %s" % (arch, deb.name))
        by_arch.setdefault(arch, []).append(deb)

    release_files = []
    for arch in [a for a in ARCHES if a in by_arch]:
        bin_dir = dist_dir / args.component / ("binary-" + arch)
        bin_dir.mkdir(parents=True)
        paragraphs = []
        for deb in by_arch[arch]:
            shutil.copy2(deb, bin_dir / deb.name)
            # apt resolves Filename against the repository root, so it must
            # include dists/<suite>/ - not just <component>/binary-<arch>/.
            rel = "/".join(["dists", args.suite, args.component,
                            "binary-" + arch, deb.name])
            paragraphs.append(packages_entry(deb, rel))
        packages = bin_dir / "Packages"
        packages.write_text("\n".join(paragraphs))
        with open(packages, "rb") as src, gzip.GzipFile(
            filename="", mode="wb", fileobj=open(str(packages) + ".gz", "wb"), mtime=0
        ) as dst:
            shutil.copyfileobj(src, dst)
        for name in ("Packages", "Packages.gz"):
            p = bin_dir / name
            release_files.append(("/".join([args.component, "binary-" + arch, name]), p))

    release = write_release(dist_dir, args.suite, args.component, args.origin,
                            [a for a in ARCHES if a in by_arch], release_files)
    release_sha = hash_file(release, "sha256")

    signed = bool(args.sign)
    if signed:
        sign_release(release, args.sign, site_dir)
        print("signed: dists/%s/InRelease" % args.suite)
    else:
        (site_dir / "zipalign-archive-keyring.gpg").unlink(missing_ok=True)

    # Checksums of everything published, so a download can be verified by hand.
    sums = []
    for path in sorted(out_dir.rglob("*")):
        if path.is_file() and "build" not in path.relative_to(out_dir).parts[:1] \
                and path.name not in ("SHA256SUMS",):
            rel = path.relative_to(out_dir)
            if rel.parts[0] in ("dists",):
                sums.append("%s  %s" % (hash_file(path, "sha256"), rel))
    (out_dir / "SHA256SUMS").write_text("\n".join(sums) + "\n")

    values = {
        "__BASE_URL__": base_url,
        "__APT_BASE__": apt_base,
        "__REPO_NAME__": repo_name,
        "__SUITE__": args.suite,
        "__COMPONENT__": args.component,
        "__ARCH_LIST__": " ".join([a for a in ARCHES if a in by_arch]),
        "__RELEASE_SHA256__": release_sha,
        "__VERSION__": field(read_control(debs[0]), "Version"),
        "__APT_OPTIONS__": "" if signed else "[trusted=yes]",
        "__KEYRING_SETUP__": (
            'KEYRING="$PREFIX/etc/apt/trusted.gpg.d/zipalign.gpg"\n'
            'mkdir -p "$(dirname "$KEYRING")"\n'
            'curl -fsSL "$BASE/zipalign-archive-keyring.gpg" -o "$KEYRING" '
            '|| die "could not download the repository signing key"'
        ) if signed else "KEYRING=",
    }
    for name in ("install.sh", "remove.sh"):
        target = site_dir / name
        target.write_text(render(tpl_dir / (name + ".in"), values))
        target.chmod(0o755)

    (site_dir / "index.html").write_text(render(tpl_dir / "index.html.in", {
        **values,
        "__OWNER__": args.owner,
        "__GITHUB__": args.github,
        "__INSTAGRAM__": args.instagram,
        "__CREDIT1__": args.credit1,
        "__CREDIT2__": args.credit2,
    }))

    print("repository: %s/dists/%s" % (repo_name, args.suite))
    print("  architectures: %s" % " ".join([a for a in ARCHES if a in by_arch]))
    print("  packages:      %d" % len(debs))
    print("  apt base:      %s" % apt_base)
    print("  release sha256: %s" % release_sha)
    if not signed:
        print("  note: unsigned, apt uses [trusted=yes]")


if __name__ == "__main__":
    try:
        main()
    except subprocess.CalledProcessError as exc:
        print("error: command failed: %s" % " ".join(exc.cmd), file=sys.stderr)
        sys.exit(1)
