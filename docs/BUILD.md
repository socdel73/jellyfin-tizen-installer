# Build Jellyfin for Tizen

This guide builds the official Jellyfin Web client, embeds it in the official
Tizen wrapper, and creates the Tizen Web build output. Packaging and signing are
completed in [Signing](SIGNING.md).

## 1. Choose compatible source versions

The Jellyfin project recommends matching the Jellyfin Web version to the server
version. Select an explicit stable branch or tag rather than relying silently on
the default branch.

In the commands below, replace `<WEB_BRANCH>` with the chosen branch or tag:

```sh
cd <WORKSPACE>
git clone --branch <WEB_BRANCH> https://github.com/jellyfin/jellyfin-web.git
git clone https://github.com/jellyfin/jellyfin-tizen.git
```

If the repositories already exist, inspect their status before switching
revisions. Do not discard local work merely to follow this guide.

For a reproducible build, record the public commit identifiers:

```sh
git -C <WORKSPACE>/jellyfin-web rev-parse HEAD
git -C <WORKSPACE>/jellyfin-tizen rev-parse HEAD
```

Commit identifiers are safe to publish. Device details, server addresses, and
certificate information are not.

## 2. Build Jellyfin Web

Install the locked dependencies and create a production build:

```sh
cd <WORKSPACE>/jellyfin-web
npm ci --no-audit
USE_SYSTEM_FONTS=1 npm run build:production
```

`USE_SYSTEM_FONTS=1` removes bundled fonts that are not needed by this target and
reduces package size. The upstream Tizen project requires this approach for
Jellyfin Web 10.9 and newer.

Expected result:

```text
<WORKSPACE>/jellyfin-web/dist/
```

Do not continue if the command exits unsuccessfully or `dist/` is missing.

For development diagnostics, upstream also provides:

```sh
npm run build:development
```

Use a production build for normal installation. A development build can be
larger and is not the final compatibility test.

## 3. Prepare the Tizen interface

Install the Tizen wrapper dependencies while pointing them at the Web build:

```sh
cd <WORKSPACE>/jellyfin-tizen
JELLYFIN_WEB_DIR=../jellyfin-web/dist npm ci --no-audit
```

Expected result:

```text
<WORKSPACE>/jellyfin-tizen/www/
```

If `jellyfin-web/dist/` changes, repeat this step so `www/` contains the updated
client. Do not assume that rebuilding Jellyfin Web automatically refreshes the
Tizen wrapper.

## 4. Build the Tizen Web project

From `jellyfin-tizen`, run the exclusions used by the upstream project:

```sh
cd <WORKSPACE>/jellyfin-tizen
tizen build-web -e ".*" -e gulpfile.babel.js -e README.md -e "node_modules/*" -e "package*.json" -e "yarn.lock"
```

Expected result:

```text
<WORKSPACE>/jellyfin-tizen/.buildResult/
```

The command excludes development-only files from the TV package. Review errors
before packaging; a populated directory alone does not prove a successful build.

## 5. Build checks

Before signing, verify:

- [ ] both source repositories are the intended public revisions;
- [ ] `jellyfin-web/dist/` was produced by a successful build;
- [ ] `jellyfin-tizen/www/` was regenerated after the Web build;
- [ ] `tizen build-web` exited successfully;
- [ ] `.buildResult/` contains the application payload and `config.xml`;
- [ ] no certificate, key, password, device address, or server configuration was
      copied into the source or output; and
- [ ] the build log contains no unresolved fatal error.

## Tizen 5 considerations

Tizen 5 compatibility cannot be established by compilation alone. Keep these
constraints in mind:

- newer browser APIs or codecs used by a newer Web client may not behave like
  they do on a current TV;
- package size and memory use matter more on older hardware;
- emulator behavior is useful but not authoritative for a physical TV;
- the Web client branch should remain compatible with the Jellyfin server; and
- a successful `.wgt` installation must be followed by the manual runtime tests
  in [Installation](INSTALLATION.md#manual-validation-on-the-tv).

Do not apply undocumented source patches merely because the target runs Tizen 5.
First capture the exact error, source revisions, and failing test, then compare
the behavior with upstream issues.

## Rebuilding

When only `jellyfin-web` changes, use this order:

1. rebuild `jellyfin-web/dist/`;
2. rerun `npm ci` in `jellyfin-tizen` with `JELLYFIN_WEB_DIR` set;
3. rerun `tizen build-web`; and
4. package again with the intended certificate profile.

Reusing an old `.buildResult/` or `.wgt` can make a test appear to use code that
was never included.

## Reference

- [Jellyfin for Tizen: Build Process](https://github.com/jellyfin/jellyfin-tizen#build-process)
