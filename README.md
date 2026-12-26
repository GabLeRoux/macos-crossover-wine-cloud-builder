# MacOS CrossOver FOSS built from the Cloud

<!-- ALL-CONTRIBUTORS-BADGE:START - Do not remove or modify this section -->
[![All Contributors](https://img.shields.io/badge/all_contributors-3-orange.svg?style=flat-square)](#contributors-)
<!-- ALL-CONTRIBUTORS-BADGE:END -->


[![.github/workflows/build_local.yml](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/actions/workflows/build_local.yml/badge.svg)](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/actions/workflows/build_local.yml)

Let's build [FOSS CrossOver][foss-crossover] for macOS in the cloud! I found [some gists][crossover-gist] and I asked myself why don't we use the cloud and the free open source builders to build this? Here it is.

## Download

Get a build from the [releases](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/releases). Each one has Wine, DXVK, their source code and checksums, and its notes say how to install and verify the files.

These are unofficial community builds of Wine, compiled from the open source code that CodeWeavers publishes for CrossOver. They are not CrossOver and do not include the CrossOver application. They are not made, endorsed or supported by CodeWeavers. CrossOver is a trademark of CodeWeavers, Inc.

| CrossOver sources | Wine | Status |
| --- | --- | --- |
| 26.0.0, 26.1.0, 26.2.0, 26.3.0 | 11.0 | Built by the GitHub action |
| 23 to 25 | 8.0.1 to 10.0 | Not supported. These versions are [reported][legacy-wine] not to build with the current Homebrew toolchain without major workarounds. With 25.1.1, DXVK was built but the configuration of Wine failed: `distversion.h` is missing from the sources |
| 19 to 22 | | Not supported. They need the `wine32on64` compiler from `gcenx/wine/cx-llvm`, which was [removed from the tap][cx-llvm-removed] in January 2025 |

### Known limits

- Wine is built for Intel, so an Apple silicon Mac needs Rosetta 2. macOS 28 and later will need a Wine built for arm64, which this project does not make.
- FreeType, GnuTLS, MoltenVK and SDL2 are not included. Wine loads them from an Intel Homebrew (in `/usr/local`) if they are there. Homebrew removes its Intel packages each time a formula is updated, so installing them can mean compiling them.
- Only command line programs are tested. Graphical programs, games and DXVK are not.
- The DXVK archive is for Direct3D 10 and 11. Its `setup_dxvk.sh` expects a `wine64` binary, so copy the files by hand: `x64/*.dll` to `system32` and `x32/*.dll` to `syswow64` in the `drive_c/windows` folder of your Wine prefix, then set `d3d10`, `d3d10_1`, `d3d10core`, `d3d11` and `dxgi` to "native" in the Libraries tab of `winecfg`.

This is `notepad.exe` running in an older build, on macOS 10.15:
![Notepad running in wine](doc/wine64_notepad.png)

## Inspiration

I learned about [Free and Open Source Software Code for CrossOver][foss-crossover] and found [this gist][crossover-gist].

## How this works?

[`build.yml`](./.github/workflows/build.yml) makes an archive with the sources, checked against [`sources.sha256`](./sources.sha256), then builds Wine and DXVK from that archive with [`build_local.sh`](./build_local.sh). It runs on `macos-15-intel`, because it needs an Intel Homebrew, and takes about two hours. Two workflows use it:

- [`build_local.yml`](./.github/workflows/build_local.yml) checks pull requests and `main`. Its [artifacts](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/actions/workflows/build_local.yml) expire after 90 days.
- [`release.yml`](./.github/workflows/release.yml) makes the releases.

Two things can break the build later: GitHub retiring its Intel runners, and Homebrew, which [no longer builds packages for Intel Macs][homebrew-tiers] and plans to stop running on them in or after September 2027.

### How to make a release

1. Run the [Release workflow](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/actions/workflows/release.yml) from `main`. Choose the version and keep "dry run" on to build and check everything without a release.
2. Run it again with "dry run" off. It creates the tag, for example `26.3.0-1`, and publishes the release once all its files are uploaded and checked.

A release is never replaced. To build the same version again, use the next build number. To add a version, add its SHA-256 to `sources.sha256` and its number to the lists in `build_local.yml` and `release.yml`. The build stops if a bundled library is not in [`licences.txt`](./licences.txt), or if an archive has an unexpected file.

## Can I run the build locally?

It will only work if you're on macOS with an Intel Homebrew in `/usr/local`, but yes.
Clone the project, read the scripts first, then feel free to run [`build_local.command`](./build_local.command) 👍.
The GitHub action runs the same [`build_local.sh`](./build_local.sh).
It contains some variables to allow for customizations, such as `CROSS_OVER_VERSION`.
You can also run it from the source archive of a release, after unpacking it.

Note, that this is an [MIT](LICENSE.md) repo. If you break something on your system doing so, it's your fault 😉

## Can I contribute?

Definitely. Feel free to send PRs 🚀

## References / Links / Possibly helpful resources
See  for some technical details.
* [Starting point for this][crossover-gist].
* [Free and Open Source Software Code for CrossOver][foss-crossover]
* [How to compile codeweavers crossover from source][alex4386]
* [Some technical details][mails-dec2019]
* [How to install/about wine on mac][wine-on-mac]
* [Winehq style macOS Builds][winehq-style]
* [Detailed build script form phoenics][phoenics-winebuild]

[legacy-wine]: https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/issues/51
[cx-llvm-removed]: https://github.com/Gcenx/homebrew-wine/commit/f94a82c27ab21af4e00c723cf79598423dabeb64
[homebrew-tiers]: https://docs.brew.sh/Support-Tiers
[crossover-gist]: https://gist.github.com/sarimarton/471e9ff8046cc746f6ecb8340f942647
[foss-crossover]: https://www.codeweavers.com/crossover/source
[alex4386]: https://gist.github.com/Alex4386/4cce275760367e9f5e90e2553d655309
[mails-dec2019]: https://www.winehq.org/pipermail/wine-devel/2019-December/156602.html
[wine-on-mac]: https://github.com/Gcenx/wine-on-mac
[winehq-style]: https://github.com/Gcenx/macOS_Wine_builds
[phoenics-winebuild]: https://github.com/PhoenicisOrg/phoenicis-winebuild/blob/cf86dd3c98ba0b8fdbd5f9fc02bc5a4c15587ee9/builders/scripts/builder_darwin_x86on64_wine#L42-L46

## Contributors ✨

Thanks goes to these wonderful people ([emoji key](https://allcontributors.org/docs/en/emoji-key)):

<!-- ALL-CONTRIBUTORS-LIST:START - Do not remove or modify this section -->
<!-- prettier-ignore-start -->
<!-- markdownlint-disable -->
<table>
  <tr>
    <td align="center"><a href="https://gableroux.com"><img src="https://avatars.githubusercontent.com/u/1264761?v=4?s=100" width="100px;" alt=""/><br /><sub><b>Gabriel Le Breton</b></sub></a><br /><a href="https://github.com/GabLeRoux/macos-crossover-cloud-build/commits?author=GabLeRoux" title="Code">💻</a></td>
    <td align="center"><a href="https://github.com/dasmy"><img src="https://avatars.githubusercontent.com/u/5322274?v=4?s=100" width="100px;" alt=""/><br /><sub><b>Mathias</b></sub></a><br /><a href="https://github.com/GabLeRoux/macos-crossover-cloud-build/commits?author=dasmy" title="Code">💻</a></td>
        <td align="center"><a href="https://github.com/Gcenx"><img src="https://avatars.githubusercontent.com/u/38226388?v=4?s=100" width="100px;" alt=""/><br /><sub><b>Gcenx</b></sub></a><br /><a href="https://github.com/GabLeRoux/macos-crossover-cloud-build/commits?author=Gcenx" title="Code">💻</a></td>
  </tr>
</table>

<!-- markdownlint-restore -->
<!-- prettier-ignore-end -->

<!-- ALL-CONTRIBUTORS-LIST:END -->

## License

The scripts of this repository are under the [MIT](LICENSE.md) license © [Gabriel Le Breton](https://gableroux.com).

The MIT license does not cover the builds. Wine is under the GNU LGPL 2.1 or later, DXVK under the zlib license, and the libraries they include have their own licenses. Each archive has a `NOTICE` file and all the texts in its `LICENSES` folder.
