# Install Jellyfin on a Samsung TV

Install only a package that you built from trusted source and signed with a
certificate profile authorized for the target TV.

## 1. Enable Developer Mode

Samsung's exact menu flow varies by model and firmware. On many Tizen TVs:

1. open **Apps**;
2. enter the Developer Mode sequence documented by Samsung for the model;
3. enable **Developer Mode**;
4. enter the development computer address when the TV requests it; and
5. restart the TV completely.

Use `<TV_ADDRESS>` only for the TV's address in local commands. The address the
TV requests in its Developer Mode dialog may instead be the development
computer's address. Read the on-screen label carefully and follow Samsung's
current device instructions.

Do not write either address into this repository.

## 2. Connect with SDB

Confirm that the TV and computer are on the same trusted network, then run:

```sh
sdb connect <TV_ADDRESS>
sdb devices
```

Expected result: `sdb devices` lists the TV as an online device and shows a
target identifier. Use that exact identifier as `<TV_TARGET>`.

If more than one device or emulator is listed, always pass `-t <TV_TARGET>` to
the Tizen CLI. Do not rely on an implicit default target.

## 3. Permit developer installation

Use Tizen Studio Device Manager's **Permit to install applications** action, or:

```sh
tizen install-permit -t <TV_TARGET>
```

If authorization fails, verify the certificate profile and registered TV before
repeating the command. See [Signing](SIGNING.md).

## 4. Install the package

From the directory containing the signed package:

```sh
tizen install -n <PACKAGE_FILE> -t <TV_TARGET>
```

Alternatively, use an explicit package directory as supported by the installed
Tizen CLI version:

```sh
tizen install -t <TV_TARGET> --name <PACKAGE_FILE> -- <PACKAGE_DIRECTORY>
```

Do not mix a full path in `<PACKAGE_FILE>` with a separate package directory
unless the installed CLI documents that form. `tizen install --help` is the
local authority for the exact syntax supported by that version.

Wait for an explicit successful installation result. A successful SDB
connection does not prove the package was installed.

## 5. Launch Jellyfin

Open **Apps** on the TV and locate Jellyfin. The app may appear under downloaded
or developer applications depending on the firmware.

On first launch, enter the Jellyfin server details directly on the TV. Never add
the server address, access token, username, or password to this repository or a
shared build log.

## Reinstall or update

In many environments, installing a newer package with the same application and
author identity updates the existing application. This behavior must be tested
on the target TV.

Before an update:

- preserve the same author certificate when continuity is required;
- rebuild and sign the new `.wgt` deliberately;
- confirm its source revisions; and
- be prepared for local app data to be reset if uninstalling is necessary.

Do not uninstall first unless an update has failed and loss of local application
state is acceptable.

To inspect the locally supported uninstall syntax:

```sh
tizen uninstall --help
```

If an uninstall is required, obtain the application identifier from trusted
local tooling and represent it as `<APP_ID>` in notes. Do not guess it from the
display name.

## Manual validation on the TV

Installation is complete only after checking the application on the physical TV.
For Tizen 5, perform every applicable test:

- [ ] Jellyfin appears in Apps and launches repeatedly.
- [ ] The initial screen renders without a blank page or permanent spinner.
- [ ] A server can be added interactively without embedding it in the package.
- [ ] Login succeeds with a non-administrator test account where possible.
- [ ] Remote-control directional navigation, Back, Select, and playback controls
      behave correctly.
- [ ] Library pages, item details, images, and search render correctly.
- [ ] A known-compatible video starts and seeks correctly.
- [ ] A second item with different codec or container characteristics is tested.
- [ ] Subtitle enable/disable and audio-track selection are tested.
- [ ] Pause, resume, stop, and return-to-library behavior work.
- [ ] The app launches again after the TV is restarted.
- [ ] The Jellyfin server shows the expected client session without exposing
      credentials in captured logs.

Record the TV's Tizen version, firmware, Jellyfin server version, source commit
identifiers, and test outcome in a private validation record when necessary.
Publish only non-sensitive compatibility findings.

## Disconnect after testing

When development work is complete:

```sh
sdb disconnect <TV_ADDRESS>
```

Consider disabling Developer Mode if the TV is no longer used for development.
This is a manual security decision and may require another TV restart.

## References

- [Jellyfin for Tizen: Deployment](https://github.com/jellyfin/jellyfin-tizen#deployment)
- [Samsung: Connecting to TV Device](https://developer.samsung.com/smarttv/develop/tools/additional-tools/vscode/connecting-to-tv-device.html)
- [Samsung: Command Line Interface](https://developer.samsung.com/smarttv/develop/getting-started/using-sdk/command-line-interface.html)
