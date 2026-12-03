SHELL := /usr/bin/env bash

# make            -> packages + repository files in this folder,
#                    install.sh / remove.sh / index.html one level up
# make debs       -> only the .deb files (from binaries/)
# make check      -> verify packages, metadata, hashes and scripts
# make live       -> verify the DEPLOYED url over HTTP (needs network)
# make clean      -> remove build output
# make repo SIGN_KEY=<gpg key id>    -> sign the repository with GPG
# make source     -> build zipalign from AOSP source with the NDK (needs ANDROID_NDK_HOME)
# BIN_DIR=build/bin make debs        -> package your own build instead of binaries/

.PHONY: all debs repo check clean source live

all: repo

debs:
	@bash build/make-deb.sh

repo: debs
	@bash build/gen-repo.sh

check:
	@bash build/check.sh

# check the deployed URL over HTTP
live:
	@bash build/verify-live.sh

source:
	@bash build/fetch-sources.sh
	@bash build/build-zipalign.sh

clean:
	@rm -rf build/debs build/.stage build/bin dists SHA256SUMS ../install.sh ../remove.sh ../index.html
	@echo "cleaned"
