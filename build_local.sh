#!/usr/bin/env arch -x86_64 bash

set -e

printtag() {
    # GitHub Actions tag format
    echo "::$1::${2-}"
}

begingroup() {
    printtag "group" "$1"
}

endgroup() {
    printtag "endgroup"
}

export GITHUB_WORKSPACE=$(pwd)

if [ -z "$CROSS_OVER_VERSION" ]; then
    export CROSS_OVER_VERSION=26.3.0
    echo "CROSS_OVER_VERSION not set building crossover-wine-${CROSS_OVER_VERSION}"
fi

# Older sources need a compiler that is not available anymore, see README.md
if [[ ${CROSS_OVER_VERSION%%.*} -lt 26 ]]; then
    echo "CrossOver ${CROSS_OVER_VERSION} is not supported, 26.0.0 is the oldest supported version"
    exit 1
fi

# crossover source code to be downloaded
export CROSS_OVER_SOURCE_URL=https://media.codeweavers.com/pub/crossover/source/crossover-sources-${CROSS_OVER_VERSION}.tar.gz
export CROSS_OVER_LOCAL_FILE=crossover-${CROSS_OVER_VERSION}
# directories / files inside the downloaded tar file directory structure
export WINE_CONFIGURE=$GITHUB_WORKSPACE/sources/wine/configure
export DXVK_BUILDSCRIPT=$GITHUB_WORKSPACE/sources/dxvk/package-release.sh
# build directories
export BUILDROOT=$GITHUB_WORKSPACE/build
# target directory for installation
export INSTALLROOT=$GITHUB_WORKSPACE/install
export PACKAGE_UPLOAD=$GITHUB_WORKSPACE/upload
# artifact names
export WINE_INSTALLATION=wine-cx${CROSS_OVER_VERSION}
export DXVK_INSTALLATION=dxvk-cx${CROSS_OVER_VERSION}

# Need to ensure Intel brew actually exists
if ! command -v "/usr/local/bin/brew" &> /dev/null
then
    echo "</usr/local/bin/brew> could not be found"
    echo "An Intel brew installation is required"
    exit 1
fi

# Manually configure $PATH
export PATH="/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin:/Library/Apple/usr/bin"


begingroup "Installing Dependencies"
# build dependencies
brew install \
    bison \
    gettext \
    mingw-w64 \
    pkgconfig

# runtime dependencies for crossover-wine
brew install \
    freetype \
    gnutls \
    molten-vk \
    sdl2
endgroup


export CC=clang
export CXX=clang++
export BISON="$(brew --prefix bison)/bin/bison"

# Xcode12 by default enables '-Werror,-Wimplicit-function-declaration' (49917738)
# this causes wine(64) builds to fail so needs to be disabled.
# https://developer.apple.com/documentation/xcode-release-notes/xcode-12-release-notes
export CFLAGS="-g -O2 -Wno-implicit-function-declaration -Wno-deprecated-declarations -Wno-format"
export LDFLAGS="-Wl,-headerpad_max_install_names"

# avoid weird linker errors with Xcode 10 and later
export MACOSX_DEPLOYMENT_TARGET=10.14

export CROSSCFLAGS="-g -O2"

export SDL2_CFLAGS="-I$(brew --prefix sdl2)/include -I$(brew --prefix sdl2)/include/SDL2"
export ac_cv_lib_soname_MoltenVK="libMoltenVK.dylib"
export ac_cv_lib_soname_vulkan=""


begingroup "Download & extracting source"
if [[ ! -f ${CROSS_OVER_LOCAL_FILE}.tar.gz ]]; then
    curl --fail --location -o ${CROSS_OVER_LOCAL_FILE}.tar.gz ${CROSS_OVER_SOURCE_URL}
fi


if [[ -d "${GITHUB_WORKSPACE}/sources" ]]; then
    rm -rf ${GITHUB_WORKSPACE}/sources
fi
tar xf ${CROSS_OVER_LOCAL_FILE}.tar.gz
endgroup


if [[ ! -f "${PACKAGE_UPLOAD}/${DXVK_INSTALLATION}.tar.gz" ]]; then
    begingroup "Installing dependencies for DXVK"
    brew install glslang
    # The Homebrew meson pulls in a python that has to be built from source on Intel
    python3 -m venv ${BUILDROOT}/meson
    ${BUILDROOT}/meson/bin/pip install meson ninja
    export PATH="${BUILDROOT}/meson/bin:${PATH}"
    endgroup

    begingroup "Applying patches to DXVK"
    pushd sources/dxvk
    patch -p1 < ${GITHUB_WORKSPACE}/dxvk-mingw-w64-14.patch
    popd
    endgroup

    begingroup "Build DXVK"
    mkdir -p ${INSTALLROOT}/${DXVK_INSTALLATION}
    ${DXVK_BUILDSCRIPT} ${CROSS_OVER_VERSION} ${INSTALLROOT}/${DXVK_INSTALLATION} --no-package
    endgroup

    begingroup "Tar DXVK"
    pushd ${INSTALLROOT}
    tar -czf ${DXVK_INSTALLATION}.tar.gz ${DXVK_INSTALLATION}
    popd
    endgroup

    begingroup "Upload DXVK"
    mkdir -p ${PACKAGE_UPLOAD}
    cp ${INSTALLROOT}/${DXVK_INSTALLATION}.tar.gz ${PACKAGE_UPLOAD}/
    endgroup
fi


# --with-opengl would require EGL, OpenGL.framework is found without it
begingroup "Configure wine-${CROSS_OVER_VERSION}"
mkdir -p ${BUILDROOT}/wine-${CROSS_OVER_VERSION}
pushd ${BUILDROOT}/wine-${CROSS_OVER_VERSION}
${WINE_CONFIGURE} \
    --disable-option-checking \
    --enable-archs=i386,x86_64 \
    --disable-winedbg \
    --disable-tests \
    --without-alsa \
    --without-capi \
    --with-coreaudio \
    --with-cups \
    --without-dbus \
    --without-fontconfig \
    --with-freetype \
    --with-gettext \
    --without-gettextpo \
    --without-gphoto \
    --with-gnutls \
    --without-gssapi \
    --without-gstreamer \
    --without-inotify \
    --without-krb5 \
    --with-mingw \
    --without-netapi \
    --with-opencl \
    --without-oss \
    --with-pcap \
    --with-pthread \
    --without-pulse \
    --without-sane \
    --with-sdl \
    --without-udev \
    --with-unwind \
    --without-usb \
    --without-v4l2 \
    --without-x
popd
endgroup


begingroup "Build wine-${CROSS_OVER_VERSION}"
pushd ${BUILDROOT}/wine-${CROSS_OVER_VERSION}
make -k -j$(sysctl -n hw.ncpu 2>/dev/null)
popd
endgroup


begingroup "Install wine-${CROSS_OVER_VERSION}"
pushd ${BUILDROOT}/wine-${CROSS_OVER_VERSION}
make install-lib DESTDIR="${INSTALLROOT}/${WINE_INSTALLATION}"
popd
endgroup


begingroup "Tar Wine"
pushd ${INSTALLROOT}
tar -czvf ${WINE_INSTALLATION}.tar.gz ${WINE_INSTALLATION}
popd
endgroup


begingroup "Upload Wine"
mkdir -p ${PACKAGE_UPLOAD}
cp ${INSTALLROOT}/${WINE_INSTALLATION}.tar.gz ${PACKAGE_UPLOAD}/
endgroup
