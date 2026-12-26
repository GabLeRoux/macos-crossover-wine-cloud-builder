# Shared by build_local.sh and make_source_archive.sh, which run it from the
# root of the repository (or of an unpacked source archive) with
# CROSS_OVER_VERSION set.
# shellcheck disable=SC2034 # the names are used by the scripts that source this

# macOS tar must not add ._ files for the extended attributes
export COPYFILE_DISABLE=1

fail() {
    echo "$*" >&2
    exit 1
}

# Puts the Wine and DXVK sources in sources/, the only parts that are built.
fetch_sources() {
    local archive="crossover-sources-${CROSS_OVER_VERSION}.tar.gz"
    local expected

    # Already there, in an unpacked source archive or from an earlier build
    if [[ -f sources/VERSION && "$(cat sources/VERSION)" == "${CROSS_OVER_VERSION}" ]]; then
        check_licences
        return
    fi

    expected="$(grep -F "  ${archive}" sources.sha256)" ||
        fail "CrossOver ${CROSS_OVER_VERSION} is not in sources.sha256, see README.md"
    if [[ ! -f "${archive}" ]]; then
        curl --fail --location --retry 3 -o "${archive}.part" \
            "https://media.codeweavers.com/pub/crossover/source/${archive}"
        mv "${archive}.part" "${archive}"
    fi
    echo "${expected}" | shasum -a 256 -c - || fail "${archive} does not have the expected SHA-256"

    rm -rf sources
    tar xf "${archive}" sources/wine sources/dxvk
    check_licences
    echo "${CROSS_OVER_VERSION}" > sources/VERSION
}

# Every bundled library needs a licence file that is listed in licences.txt
check_licences() {
    local archive path dir
    while read -r archive path; do
        case "${archive}" in
            wine|dxvk) [[ -s "sources/${path}" ]] || fail "Missing licence file: sources/${path}" ;;
        esac
    done < licences.txt
    for dir in sources/wine/libs/*/; do
        dir="${dir#sources/}"
        dir="${dir%/}"
        grep -qE "^(own ${dir}|wine ${dir}/.*)$" licences.txt ||
            fail "${dir} is not in licences.txt: review its licence and add it"
    done
}

# Names of the archives, for example wine-11.0-from-crossover-sources-26.3.0-1-macos-x86_64
set_names() {
    local suffix="from-crossover-sources-${CROSS_OVER_VERSION}-${BUILD_NUMBER:-dev}"
    WINE_VERSION="$(sed 's/^Wine version //' sources/wine/VERSION)"
    DXVK_VERSION="$(cat sources/dxvk/RELEASE)"
    WINE_NAME="wine-${WINE_VERSION}-${suffix}-macos-x86_64"
    DXVK_NAME="dxvk-${DXVK_VERSION}-${suffix}"
    SOURCE_NAME="source-wine-dxvk-${suffix}"
}

# Prints the comments of the source files given on stdin that have a permissive
# licence, for the code of others that Wine has outside of wine/libs
print_notices() {
    local file
    while read -r file; do
        printf '======== %s\n\n' "${file#sources/}"
        awk '
            !inside && index($0, "/*") { inside = 1; comment = "" }
            inside { comment = comment $0 "\n" }
            inside && /\*\// {
                inside = 0
                if (comment ~ /Permission is hereby granted|Redistribution and use in source/) print comment
            }
        ' "${file}"
    done
}

# add_licences wine|dxvk <directory>: adds LICENSES and NOTICE
add_licences() {
    local kind="$1" target="$2" archive path
    rm -rf "${target}/LICENSES"
    mkdir -p "${target}/LICENSES"
    cp licences/common/* "licences/${kind}/"* "${target}/LICENSES/"
    while read -r archive path; do
        if [[ "${archive}" == "${kind}" ]]; then
            mkdir -p "${target}/LICENSES/$(dirname "${path}")"
            cp "sources/${path}" "${target}/LICENSES/${path}"
        fi
    done < licences.txt
    if [[ "${kind}" == wine ]]; then
        grep -rlE 'Permission is hereby granted|Redistribution and use in source' \
            --include='*.c' --include='*.h' --include='*.idl' \
            sources/wine/{dlls,include,loader,programs,server} |
            LC_ALL=C sort | print_notices > "${target}/LICENSES/wine/notices-in-source-files.txt"
    fi
    {
        if [[ "${kind}" == wine ]]; then
            cat <<EOF
Wine ${WINE_VERSION} built from the CrossOver ${CROSS_OVER_VERSION} sources

This archive contains Wine, with the changes that CodeWeavers made to it. Wine is
free software under the GNU Lesser General Public License, version 2.1 or later:
see LICENSES/wine/LICENSE and LICENSES/wine/COPYING.LIB. Wine includes vkd3d,
mpg123 and FluidSynth, which are under the same license.

It also includes other libraries. Their licenses are in LICENSES/wine/libs. The
notices of other code in Wine are in LICENSES/wine/notices-in-source-files.txt.
This software is based in part on the work of the Independent JPEG Group.
The Tahoma font of Wine is based on Bitstream Vera.
EOF
        else
            cat <<EOF
DXVK ${DXVK_VERSION} built from the CrossOver ${CROSS_OVER_VERSION} sources

This is an altered version of DXVK, not the original software. It has the changes
that CodeWeavers made to it and those of dxvk-mingw-w64-14.patch, and it has no
Direct3D 9. Its license is in LICENSES/dxvk/LICENSE. It uses the OpenVR, Vulkan
and SPIR-V headers, and its HUD uses the Source Code Pro font.
EOF
        fi
        cat <<EOF

It was compiled with GCC and mingw-w64, and contains parts of their runtime.
Their licenses are in LICENSES too.

The complete source code, with the build scripts, is in the file
${SOURCE_NAME}.tar.gz, available from the same place as this archive:
https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/releases
It comes from this file, published by CodeWeavers:
https://media.codeweavers.com/pub/crossover/source/crossover-sources-${CROSS_OVER_VERSION}.tar.gz

EOF
        cat DISCLAIMER.txt
    } > "${target}/NOTICE"
}
