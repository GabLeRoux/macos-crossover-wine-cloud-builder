# MacOS CrossOver FOSS built from the Cloud

<!-- ALL-CONTRIBUTORS-BADGE:START - Do not remove or modify this section -->
[![All Contributors](https://img.shields.io/badge/all_contributors-3-orange.svg?style=flat-square)](#contributors-)
<!-- ALL-CONTRIBUTORS-BADGE:END -->


[![.github/workflows/build_local.yml](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/actions/workflows/build_local.yml/badge.svg)](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/actions/workflows/build_local.yml)

Let's build [FOSS CrossOver][foss-crossover] for macOS in the cloud! I found [some gists][crossover-gist] and I asked myself why don't we use the cloud and the free open source builders to build this? Here it is.

## How this works?

1. See [Github Actions](https://github.com/features/actions)
2. See [`.github/workflows/build_local.yml`](./.github/workflows/build_local.yml)
3. See [`build_local.sh`](./build_local.sh)

## Which versions work?

| CrossOver | Wine | Status |
| --- | --- | --- |
| 26.3.0 | 11.0 | Built by the GitHub action |
| other 26.x | | Not tested, set `CROSS_OVER_VERSION` to try one |
| 23 to 25 | 8.0.1 to 10.0 | Not supported. These versions are [reported][legacy-wine] not to build with the current Homebrew toolchain without major workarounds |
| 19 to 22 | | Not supported. They need the `wine32on64` compiler from `gcenx/wine/cx-llvm`, which was [removed from the tap][cx-llvm-removed] in January 2025 |

The build runs on `macos-15-intel`, because it needs an Intel Homebrew. It takes a few hours, about one of them for Homebrew dependencies that have to be compiled. Two things can break it later: GitHub retiring its Intel runners, and Homebrew, which [no longer builds packages for Intel Macs][homebrew-tiers] and plans to stop running on them in or after September 2027.

This is `notepad.exe` running in an older build, on macOS 10.15:
![Notepad running in wine](doc/wine64_notepad.png)

## Inspiration

I learned about [Free and Open Source Software Code for CrossOver][foss-crossover] and found [this gist][crossover-gist].

## Where to download builds? How can I run them?

Builds are currently available as artifacts from github actions.
Simply go to [the Actions tab](https://github.com/GabLeRoux/macos-crossover-wine-cloud-builder/actions), click the newest green run from the main branch, scroll down to the artifacts and download the one you need. Artifacts expire after 90 days.

The artifact contains two tarballs, `wine-cx<version>.tar.gz` and `dxvk-cx<version>.tar.gz`. After unpacking the first one, remove the quarantine attribute using `sudo xattr -r -d com.apple.quarantine wine-cx<version>`.
Inside `usr/local/bin` you will find the `wine` binary. It runs both 32-bit and 64-bit Windows programs, there is no separate `wine32on64` or `wine64` anymore.

The second tarball is DXVK for Direct3D 10 and 11. Its `setup_dxvk.sh` expects a `wine64` binary, so copy the files by hand: `x64/*.dll` to `system32` and `x32/*.dll` to `syswow64` in the `drive_c/windows` folder of your Wine prefix, then set `d3d10`, `d3d10_1`, `d3d10core`, `d3d11` and `dxgi` to "native" in the Libraries tab of `winecfg`. We have not tested DXVK with this Wine build.

Wine is built for Intel, so an Apple Silicon Mac needs Rosetta 2. The libraries that Wine loads are not in the tarball: install `freetype`, `gnutls`, `molten-vk` and `sdl2` with an Intel Homebrew (in `/usr/local`).

## Can I run the build locally?

It will only work if you're on macOS with an Intel Homebrew in `/usr/local`, but yes.
Clone the project, read the scripts first, then feel free to run [`build_local.command`](./build_local.command) 👍.
The GitHub action runs the same [`build_local.sh`](./build_local.sh).
It contains some variables to allow for customizations.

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

[MIT](LICENSE.md) © [Gabriel Le Breton](https://gableroux.com)
