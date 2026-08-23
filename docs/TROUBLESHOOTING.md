# Troubleshooting

Diagnose one stage at a time. Capture the exact command, exit status, public
source revisions, and sanitized error message. Do not publish passwords,
certificate paths, device identifiers, network addresses, or server details.

## Fast triage

| Symptom | First check | Likely area |
| --- | --- | --- |
| `tizen` or `sdb` not found | CLI installation and `PATH` | Prerequisites |
| `npm ci` fails | Node.js version and lockfile integrity | Web or wrapper build |
| `dist/` missing | Jellyfin Web build exit status | Web build |
| `www/` missing or stale | `JELLYFIN_WEB_DIR` and wrapper preparation | Integration |
| Packaging reports certificate errors | Active profile and certificate validity | Signing |
| `sdb devices` shows no online TV | Developer Mode, network, restart | Connection |
| Install is rejected | Distributor certificate and install permission | Authorization |
| App installs but shows a blank screen | Runtime/API compatibility and logs | Tizen/Web runtime |
| App opens but media fails | Codec path, server transcoding, or wrapper issue | Runtime/server |

## Tool is not found

Symptoms:

```text
command not found: tizen
command not found: sdb
```

Checks:

1. confirm Tizen Studio and Web CLI are installed;
2. locate the `tizen` and `sdb` executables under the Tizen Studio installation;
3. invoke them by full path or add the correct directories to `PATH`; and
4. run `tizen version` and `sdb version` again.

Do not copy a machine-specific SDK path into public documentation.

## `npm ci` or Web build fails

Checks:

```sh
node --version
npm --version
git -C <WORKSPACE>/jellyfin-web status --short
```

- Confirm Node.js satisfies the current upstream requirement.
- Run `npm ci`, not an unreviewed dependency upgrade, when reproducing the
  locked build.
- Preserve the first meaningful error; later lines may be consequences.
- Verify `<WEB_BRANCH>` exists and is appropriate for the server version.
- Do not delete lockfiles or change dependencies merely to silence an error.

## `dist/`, `www/`, or `.buildResult/` is missing

Each directory belongs to a different stage:

```text
jellyfin-web build        -> jellyfin-web/dist/
wrapper preparation       -> jellyfin-tizen/www/
tizen build-web           -> jellyfin-tizen/.buildResult/
```

Repeat only the first failed or stale stage and all dependent stages after it.
Check command exit status rather than relying on directory timestamps alone.

## Package is too large

Build recent Jellyfin Web versions with:

```sh
USE_SYSTEM_FONTS=1 npm run build:production
```

Then regenerate `jellyfin-tizen/www/`, rebuild `.buildResult/`, and package
again. Do not manually remove unknown runtime assets from the finished package.

## No active certificate profile

Symptoms include packaging failures that mention a missing profile, author
certificate, distributor certificate, or signing configuration.

Checks:

1. open Tizen Studio Certificate Manager;
2. verify that a Samsung TV profile exists and is active;
3. verify author and distributor certificates are valid;
4. package explicitly with `-s <PROFILE_NAME>` if appropriate; and
5. keep all real profile information out of shared logs.

## Certificate or installation authorization is rejected

Possible causes:

- the package was signed before the target TV was added;
- the wrong profile was active;
- the distributor certificate does not contain the target DUID;
- a certificate expired or was recreated;
- installation permission was not granted after connection; or
- the package author identity differs from the installed application's identity.

Corrective sequence:

1. verify the target registration in Certificate Manager;
2. select the intended profile;
3. rebuild the `.wgt`;
4. reconnect the TV;
5. run `tizen install-permit -t <TV_TARGET>` or use Device Manager; and
6. install the newly generated package.

Do not publish the DUID, profile path, certificate content, or password while
seeking help.

## TV does not appear in `sdb devices`

Run:

```sh
sdb connect <TV_ADDRESS>
sdb devices
```

Then verify:

- Developer Mode is enabled;
- the address entered in the TV's Developer Mode dialog is the development
  computer address when Samsung's UI requests it;
- the TV was fully restarted after enabling Developer Mode;
- TV and computer can communicate on the trusted local network;
- guest-network or client-isolation rules are not blocking device traffic; and
- no stale offline target is being mistaken for the active TV.

Avoid disabling host or network security controls broadly. Test the narrowest
relevant rule and restore it after diagnosis.

## Multiple devices are listed

Use the exact target returned by:

```sh
sdb devices
```

Pass it explicitly:

```sh
tizen install -n <PACKAGE_FILE> -t <TV_TARGET>
```

This prevents installing to an emulator or another TV by mistake.

## Installation succeeds but the app is absent

- Wait for the CLI's explicit success result.
- Reopen the TV's Apps view and check its developer/downloaded section.
- Restart the TV once.
- Confirm the command targeted the expected online device.
- Check whether an existing app with the same identifier was updated.

Do not equate a successful package transfer with a successful TV installation.

## Blank screen, spinner, or immediate exit

This is especially important on Tizen 5. Separate wrapper failures from Web
client failures:

1. reproduce after a cold TV restart;
2. confirm the exact public commits used for both repositories;
3. determine whether the same package launches in a compatible emulator;
4. use Tizen Studio's supported Web application debugging tools to capture a
   sanitized console error;
5. check for unsupported Web APIs, syntax, memory pressure, or missing assets;
6. verify `www/` was regenerated from the intended `dist/`; and
7. compare with open issues in `jellyfin-tizen` and `jellyfin-web`.

A blank screen alone does not prove that Tizen 5 is unsupported. It also does
not prove the package is compatible merely because installation succeeded.

## Playback problems

Classify the failure before changing the build:

- **wrapper or TV runtime:** remote events, lifecycle, or Tizen-specific APIs;
- **Jellyfin Web:** interface, playback orchestration, or browser behavior;
- **media path:** container, codec, resolution, bitrate, subtitles, or audio;
- **server:** direct play decision, remuxing, transcoding, or server-side error.

Test one known-compatible item and one deliberately different item. Review
sanitized client and server evidence. Do not include media names, user names,
server addresses, tokens, or private paths in a public issue.

Report wrapper-specific problems to
[`jellyfin-tizen`](https://github.com/jellyfin/jellyfin-tizen/issues) and general
Web client problems to
[`jellyfin-web`](https://github.com/jellyfin/jellyfin-web/issues), including the
minimal reproducible facts.

## Safe issue report template

```text
TV platform: Tizen <MAJOR_VERSION>
TV model family: <GENERIC_MODEL_FAMILY>
Firmware: <FIRMWARE_VERSION>
jellyfin-tizen commit: <PUBLIC_COMMIT_ID>
jellyfin-web commit: <PUBLIC_COMMIT_ID>
Jellyfin server version: <SERVER_VERSION>
Stage: <BUILD|SIGN|CONNECT|INSTALL|LAUNCH|PLAYBACK>
Expected: <EXPECTED_RESULT>
Observed: <SANITIZED_RESULT>
Minimal reproduction: <SANITIZED_STEPS>
```

Review the report against [Security](SECURITY.md) before publishing it.
