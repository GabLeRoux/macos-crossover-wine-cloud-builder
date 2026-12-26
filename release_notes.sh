#!/usr/bin/env bash

# Prints the notes of a release: release_notes.sh <folder with its files>

set -euo pipefail
dist="$(cd -- "${1:?folder with the files of the release}" && pwd)"
cd -- "$(dirname "${BASH_SOURCE[0]}")"
: "${CROSS_OVER_VERSION:?}" "${GITHUB_REPOSITORY:?}" "${GITHUB_SHA:?}"

name_of() { (cd "${dist}" && ls "$1"-*.tar.gz); }
wine="$(name_of wine)"
dxvk="$(name_of dxvk)"
source="$(name_of source)"
wine_version="$(cut -d- -f2 <<< "${wine}")"
dxvk_version="$(cut -d- -f2 <<< "${dxvk}")"
source_url="https://media.codeweavers.com/pub/crossover/source/crossover-sources-${CROSS_OVER_VERSION}.tar.gz"
source_sha="$(grep -F "  crossover-sources-${CROSS_OVER_VERSION}.tar.gz" sources.sha256 | cut -d' ' -f1)"

cat <<EOF
> $(tr '\n' ' ' < DISCLAIMER.txt)

Wine ${wine_version} for macOS, built from the CrossOver ${CROSS_OVER_VERSION} sources. It runs 32-bit and 64-bit Windows programs.

| File | Content |
| --- | --- |
| \`${wine}\` | Wine ${wine_version} |
| \`${dxvk}\` | DXVK ${dxvk_version} for Direct3D 10 and 11, optional |
| \`${source}\` | Source code of both, with the build scripts |
| \`SHA256SUMS\` | Checksums of the three archives |

## Requirements

- An Intel Mac, or an Apple silicon Mac with Rosetta 2.
- Wine is compiled for macOS 10.14 or later. The build only starts it on macOS 15.
- Some libraries are not included. Wine starts without them, but it needs FreeType to show TrueType fonts, GnuTLS for secure connections, SDL2 for game controllers and MoltenVK for Vulkan. With an Intel Homebrew in \`/usr/local\`: \`arch -x86_64 /usr/local/bin/brew install freetype gnutls molten-vk sdl2\`.

## Verify

\`\`\`sh
shasum -a 256 --ignore-missing -c SHA256SUMS
gh attestation verify ${wine} --repo ${GITHUB_REPOSITORY}
\`\`\`

If one of these commands fails, do not install the files. The second one is optional. It needs the [GitHub CLI](https://cli.github.com) and checks that a workflow of this repository made the file.

## Install

\`\`\`sh
tar xzf ${wine}
xattr -dr com.apple.quarantine ${wine%.tar.gz}
${wine%.tar.gz}/usr/local/bin/wine --version
\`\`\`

The \`xattr\` command is needed after a download with a browser, because the programs are not signed by an identified developer.

## Not tested

The build checks that a 64-bit and a 32-bit command line program run. Graphical programs, games and DXVK are not tested.

## Source and licenses

- Wine is under the [GNU LGPL 2.1 or later](https://gitlab.winehq.org/wine/wine/-/blob/master/COPYING.LIB), and DXVK under the zlib license. Each archive has a \`NOTICE\` file and the license texts in \`LICENSES\`.
- Sources by CodeWeavers: ${source_url} (SHA-256 \`${source_sha}\`)
- Scripts and patch: [${GITHUB_SHA:0:7}](https://github.com/${GITHUB_REPOSITORY}/tree/${GITHUB_SHA})
EOF
