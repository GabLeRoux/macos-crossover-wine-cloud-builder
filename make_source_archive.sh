#!/usr/bin/env bash

# Makes the archive with the source code of a build: the Wine and DXVK sources of
# CodeWeavers, unchanged, and the scripts and patch of this repository.
# Unpack it and run ./build_local.sh to build from it.

set -euo pipefail
cd -- "$(dirname "${BASH_SOURCE[0]}")"
: "${CROSS_OVER_VERSION:?set the CrossOver version, for example 26.3.0}"
# shellcheck source=common.sh
source common.sh

# A build patches the sources, start from fresh ones
rm -rf sources
fetch_sources
set_names

mkdir -p upload build
stage="$(mktemp -d "${PWD}/build/source.XXXXXX")"
mkdir "${stage}/${SOURCE_NAME}"
cp -R README.md LICENSE.md DISCLAIMER.txt build_local.sh build_local.command \
    make_source_archive.sh common.sh check_archive.py sources.sha256 licences.txt \
    licences ./*.patch "${stage}/${SOURCE_NAME}/"
mv sources "${stage}/${SOURCE_NAME}/"
tar -czf "upload/${SOURCE_NAME}.tar.gz" -C "${stage}" "${SOURCE_NAME}"
rm -rf "${stage}"
python3 check_archive.py source "upload/${SOURCE_NAME}.tar.gz"
