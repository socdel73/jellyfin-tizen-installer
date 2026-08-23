# Security and privacy

This project documents a development workflow; it must not become a storage
location for credentials, certificates, private infrastructure details, or
device identity data.

## Never store in this repository

- passwords, PINs, recovery codes, tokens, cookies, or session data;
- author or distributor private keys;
- certificate bundles or exports such as `.p12`, `.pfx`, `.pem`, or `.key`;
- certificate-manager profiles or `profiles.xml`;
- Samsung account names or identifiers;
- TV addresses, DUIDs, serial numbers, or unique target names;
- Jellyfin server addresses, DNS names, credentials, API keys, or access tokens;
- private filesystem paths that reveal a person or organization;
- unredacted terminal history, screenshots, logs, or support bundles; or
- media titles or user names when they identify private activity.

Public source commit identifiers, public release versions, generic TV families,
and generic Tizen versions are normally safe when they cannot be linked to
private device identity.

## Use placeholders

Reusable documentation and issue examples must use placeholders such as:

```text
<WORKSPACE>
<WEB_BRANCH>
<TV_ADDRESS>
<TV_TARGET>
<PROFILE_NAME>
<PACKAGE_FILE>
<PACKAGE_DIRECTORY>
<APP_ID>
<SERVER_VERSION>
<PUBLIC_COMMIT_ID>
```

Angle brackets indicate a value that must be supplied locally. Do not replace
placeholders in committed documentation with values copied from a real system.

## Certificate handling

- Create and import certificates only through trusted Samsung/Tizen tooling.
- Protect private keys with strong, unique passwords.
- Store certificate backups in an encrypted, access-controlled location outside
  the source tree.
- Preserve the author certificate when application update continuity matters.
- Do not share certificate archives through issue trackers or chat transcripts.
- Revoke or replace exposed credentials according to the issuer's current
  process; deleting them from Git history is not sufficient by itself.

## Network and TV safety

- Use Developer Mode only on a trusted network.
- Permit installation only for the intended development session and target.
- Specify `<TV_TARGET>` explicitly when several devices are visible.
- Disconnect SDB when testing is complete.
- Consider disabling Developer Mode when the TV is no longer a development
  target.
- Do not expose SDB or the TV's developer interface to the public Internet.
- Do not broadly disable firewalls or network security to solve connectivity
  problems.

## Dependency and source integrity

- Clone the official Jellyfin repositories over HTTPS.
- Select explicit branches, tags, or commits for reproducible builds.
- Use `npm ci` to honor committed lockfiles.
- Review upstream security notices and release notes before distributing a
  package.
- Treat third-party prebuilt `.wgt` files as untrusted unless their provenance
  and integrity have been independently established.
- Do not publish a signed package automatically; use a separate, reviewed
  release process.

## Logs and support requests

Before sharing a command, log, screenshot, or issue report:

1. work from a copy, preserving the original privately if needed;
2. remove device and server addresses;
3. remove DUIDs, serial numbers, account data, target names, and profile paths;
4. remove tokens, cookies, credentials, certificate data, and query parameters;
5. remove personal paths, media names, and user names;
6. retain public version numbers, public commit identifiers, error codes, and
   the minimal technical sequence; and
7. reread the sanitized copy before publishing it.

Replacing only a password is insufficient if a URL, header, QR code, screenshot,
or adjacent line still contains an access token or private identifier.

## Pre-commit review

Inspect the exact changes before every commit:

```sh
git status --short
git diff --check
git diff --cached --check
git diff
git diff --cached
```

Search tracked and proposed documentation for placeholder mistakes and common
secret-bearing filenames. Adapt the patterns locally without printing secret
values into a shared log:

```sh
git grep -n -I -E '(<TV_ADDRESS>|<TV_TARGET>|<PROFILE_NAME>|<PACKAGE_FILE>)'
git status --short
```

Placeholder matches are expected. The purpose is to confirm that examples still
contain generic markers and that no generated certificate or package directory
has been staged accidentally.

Automated secret scanners can supplement this review, but they do not reliably
identify private device names, server names, media titles, or every certificate
format. Human review remains required.

## If sensitive data is exposed

1. stop sharing or publishing the affected material;
2. identify the exact data and exposure scope without repeating it publicly;
3. revoke or rotate credentials and certificates where applicable;
4. remove the material from the working tree and, if already committed, follow a
   reviewed Git-history remediation process;
5. verify remote copies, build artifacts, caches, and issue attachments; and
6. document only the sanitized lessons learned.

Do not assume that amending the latest commit or deleting a file makes a secret
unrecoverable from Git history or remote systems.
