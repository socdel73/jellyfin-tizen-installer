# Jellyfin Tizen Installer documentation

This documentation describes a public, reusable workflow for building, signing,
and installing the Jellyfin Tizen client on Samsung TVs. It gives special
attention to older televisions running Tizen 5, without assuming a particular
computer, network, TV model, or Jellyfin server.

## Documentation map

Read the guides in this order for a first installation:

1. [Prerequisites](PREREQUISITES.md) — prepare Tizen Studio, its TV extensions,
   Node.js, Git, and the target TV.
2. [Build](BUILD.md) — build `jellyfin-web`, integrate it into
   `jellyfin-tizen`, and create the unsigned build output.
3. [Signing](SIGNING.md) — create and select a Samsung TV certificate profile,
   then produce a signed `.wgt` package.
4. [Installation](INSTALLATION.md) — enable Developer Mode, connect to the TV,
   permit installation, and install the package.
5. [Troubleshooting](TROUBLESHOOTING.md) — diagnose build, signing, connection,
   installation, and runtime failures.
6. [Security](SECURITY.md) — keep credentials, certificates, device addresses,
   and environment-specific information out of version control.

## Scope

The documented workflow covers:

- building the official [`jellyfin-web`](https://github.com/jellyfin/jellyfin-web)
  project;
- embedding that build in the official
  [`jellyfin-tizen`](https://github.com/jellyfin/jellyfin-tizen) wrapper;
- packaging the application as a signed Tizen Web package (`.wgt`);
- installing the package on a developer-enabled Samsung TV; and
- identifying common failures, including issues seen more often on older
  Tizen 5 devices.

It does not provide prebuilt packages, automate certificate handling, modify TV
firmware, configure a Jellyfin server, or guarantee compatibility with every
Samsung model and firmware release.

## Conventions

Commands use generic placeholders. Replace them locally, but never commit the
real values:

| Placeholder | Meaning |
| --- | --- |
| `<WORKSPACE>` | Local directory that contains the source repositories |
| `<WEB_BRANCH>` | `jellyfin-web` branch or tag compatible with the server |
| `<TV_ADDRESS>` | Network address of the TV |
| `<TV_TARGET>` | Target name shown by `sdb devices` |
| `<PROFILE_NAME>` | Active Tizen/Samsung certificate profile name |
| `<PACKAGE_FILE>` | Path or filename of the generated `.wgt` package |
| `<APP_ID>` | Application identifier, when required for diagnostics |

Examples assume a POSIX-compatible shell. On Windows, run the equivalent Tizen
Studio `.bat` commands and adapt path syntax.

## Compatibility note for Tizen 5

Tizen 5 is an important target of this project, but “Tizen 5” alone does not
fully identify the runtime. Model year, firmware, regional variant, installed
TV SDK extensions, certificate authorization, and the selected Jellyfin Web
version can all affect the outcome. Always complete the manual validation
checklist in [Installation](INSTALLATION.md#manual-validation-on-the-tv) on the
actual target device.

## Upstream references

- [Jellyfin for Tizen: official build and deployment instructions](https://github.com/jellyfin/jellyfin-tizen)
- [Samsung: Installing TV SDK](https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/installing-tv-sdk.html)
- [Samsung: Creating Certificates](https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/creating-certificates.html)
- [Samsung: Command Line Interface](https://developer.samsung.com/smarttv/develop/getting-started/using-sdk/command-line-interface.html)
- [Samsung: Connecting to TV Device](https://developer.samsung.com/smarttv/develop/tools/additional-tools/vscode/connecting-to-tv-device.html)
