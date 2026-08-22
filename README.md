# Jellyfin Tizen Installer

Build, sign and install Jellyfin on Samsung TVs running Tizen, including older Tizen 5 devices.

## Goal

Provide a reproducible workflow to:

- Build `jellyfin-web`.
- Integrate it into `jellyfin-tizen`.
- Build the Tizen application.
- Sign the `.wgt` package with a Samsung certificate.
- Install the application on a Samsung TV using SDB.

## Security

This repository does **not** contain:

- Samsung certificates or private keys.
- Certificate passwords.
- TV IP addresses.
- Jellyfin server credentials.
- Personal server information.

Certificates and credentials remain local to the user's machine.

## Status

Initial repository structure.

Detailed installation documentation and automation scripts will be added progressively.