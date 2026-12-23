# Karere for Arch Linux

Builds [Karere](https://github.com/tobagin/karere), a WhatsApp client, from the author's source with GitHub Actions. The author publishes no binaries for Linux outside Flatpak, and the build takes too long for a USB stick.

- `.github/workflows/build.yml` looks for a new release once a day. `bump.sh` pins it (commit, CEF version and checksum), the package appears under Releases.
- The build is unchanged upstream code, but not an official build.
- Each package has a signed proof that this workflow built it: `gh attestation verify karere-<version>-x86_64.pkg.tar.zst -R legymhueck/karere-git`
- The name of the repository is older than this setup: it no longer follows the latest git commit.
- To build a version again (for example against new libraries), raise `pkgrel` in the `PKGBUILD` and push.

## License

The packaging and workflow files in this repository are licensed under the
[MIT License](LICENSE). Karere itself remains separate software under its
upstream GPL-3.0-or-later license, reflected in the package metadata.
