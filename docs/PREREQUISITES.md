# Prerequisites

Prepare the development computer and TV before building Jellyfin. Do not begin
certificate creation until the tools and device connection have been checked.

## Development computer

Install:

- [Git](https://git-scm.com/);
- Node.js 20 or a newer version supported by the current Jellyfin repositories;
- npm, supplied with Node.js;
- Tizen Studio 4.6 or newer, either the IDE or CLI distribution; and
- the packages and extensions listed below.

The official `jellyfin-tizen` instructions currently specify Tizen Studio 4.6+
and Node.js 20+. Upstream requirements can change, so check its README before a
new build.

Verify the general-purpose tools:

```sh
git --version
node --version
npm --version
```

## Tizen Studio packages

Use Tizen Studio Package Manager to install:

- the Web CLI tools;
- a Samsung TV Extension compatible with the installed Tizen Studio;
- Samsung TV Extension Tools, if offered separately; and
- Samsung Certificate Extension.

Samsung notes that certificate creation is not available in Samsung Certificate
Extension versions older than 2.0.73 after September 2025. Use a current,
supported extension rather than an archived copy.

Verify that the CLI programs are available. Add their directories to `PATH`, or
invoke them using their full installation paths:

```sh
tizen version
sdb version
```

The exact output varies by release. The important result is that both commands
run without “command not found” or missing-component errors.

## Accounts and certificates

Creating a Samsung TV certificate profile requires a Samsung Developers account.
Certificate material must remain on the development computer and outside this
repository. See [Signing](SIGNING.md) and [Security](SECURITY.md) before creating
or importing a profile.

## Source and build space

Allow enough local space for two Git repositories, Node.js dependencies, and
build artifacts. Use a neutral workspace layout such as:

```text
<WORKSPACE>/
├── jellyfin-web/
└── jellyfin-tizen/
```

The two repositories should be siblings when using the paths shown in this
guide. They do not need to be placed inside this documentation repository.

## Target TV

Before deployment, confirm that:

- the TV is a Samsung model that supports Tizen Web applications;
- Developer Mode can be enabled on the TV;
- the TV and development computer can reach each other on the same trusted
  network;
- the TV firmware is current for that model; and
- you can restart the TV after changing Developer Mode settings.

Do not record the device address, DUID, serial number, model-specific target
name, or account details in this repository.

## Tizen 5 preparation

For an older Tizen 5 television:

- prefer a stable Jellyfin Web branch compatible with the Jellyfin server;
- do not assume that success in a recent emulator guarantees success on the TV;
- keep the generated package small by building Jellyfin Web with system fonts;
- test navigation, login, playback, subtitles, audio selection, and resume on
  the physical TV; and
- keep the exact source revisions in a private build record if the result must
  be reproduced, without storing any device or certificate data.

## Preflight checklist

- [ ] `git`, `node`, and `npm` run successfully.
- [ ] Node.js satisfies the current `jellyfin-tizen` requirement.
- [ ] `tizen` and `sdb` run successfully.
- [ ] Web CLI and Samsung TV extensions are installed.
- [ ] Samsung Certificate Extension is current.
- [ ] The TV supports Developer Mode and is reachable on a trusted network.
- [ ] No sensitive values will be copied into commands saved in the repository.

## References

- [Jellyfin for Tizen](https://github.com/jellyfin/jellyfin-tizen)
- [Samsung: Installing TV SDK](https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/installing-tv-sdk.html)
- [Samsung: Command Line Interface](https://developer.samsung.com/smarttv/develop/getting-started/using-sdk/command-line-interface.html)
