# Shared settings for the zipalign Termux repository.
# Edit this file, then run:  make clean && make all

PKG_NAME="zipalign"
PKG_VERSION="1.0.0"

# Shown as "Maintainer:" inside the .deb. Keep a public address here - the
# package metadata is readable by anyone who downloads it.
PKG_MAINTAINER="Hari Jadhav <krishn-203@users.noreply.github.com>"
PKG_HOMEPAGE="https://github.com/krishn-203/zipalign"

# Who built it, and where to find them. These values are rendered into the
# website and never include a private address.
OWNER_NAME="Hari Jadhav"
GITHUB_OWNER="krishn-203"
INSTAGRAM_HANDLE="_.krishn._09"
CREDIT_ONE="@krishn-145"
CREDIT_TWO="@kalidrod"

# Where the generated repository is served from (no trailing slash).
REPO_BASE_URL="https://krishn-203.github.io/zipalign"
REPO_ORIGIN="zipalign-termux"
REPO_SUITE="termux"
REPO_COMPONENT="zipalign"

# Absolute path of $PREFIX inside a Termux installation.
# This must be hardcoded: .deb file paths are absolute.
TERMUX_PREFIX="/data/data/com.termux/files/usr"

# dpkg architecture names used by Termux, in build order.
ARCHES="aarch64 arm i686 x86_64"
