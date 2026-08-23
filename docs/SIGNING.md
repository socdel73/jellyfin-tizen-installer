# Sign the Tizen package

Every Tizen application must be signed before it can be installed or run. The
active certificate profile determines which devices can accept the package.

## Certificate model

A Samsung TV certificate profile normally contains:

- an **author certificate**, which identifies the application author; and
- one or more **distributor certificates**, which authorize installation on
  registered test devices.

The associated private keys and passwords are secrets. The TV DUID and Samsung
account information are also environment-specific data and must not be stored in
this repository.

## Create the profile

1. Install Samsung Certificate Extension in Tizen Studio Package Manager.
2. Open **Tools > Certificate Manager**.
3. Create a new **Samsung** profile for **TV**.
4. Create or select the author certificate.
5. Create a distributor certificate and register the intended test TV when the
   wizard requests its DUID.
6. Give the profile a local name represented in this guide as `<PROFILE_NAME>`.
7. Make that profile active before packaging.

Follow the current Samsung wizard and documentation. Screens, account flows, and
certificate policies can change independently of this repository.

Back up the author certificate and its password securely outside the repository.
Losing the author certificate can prevent a newly signed package from updating
an application installed under the old author identity.

## Package and sign

After completing [Build](BUILD.md), package `.buildResult` from the
`jellyfin-tizen` directory.

Using the active profile:

```sh
cd <WORKSPACE>/jellyfin-tizen
tizen package -t wgt -o . -- .buildResult
```

Or select the profile explicitly:

```sh
cd <WORKSPACE>/jellyfin-tizen
tizen package -t wgt -s <PROFILE_NAME> -o . -- .buildResult
```

Expected result:

```text
<WORKSPACE>/jellyfin-tizen/Jellyfin.wgt
```

Treat the actual output reported by the CLI as authoritative if the upstream
project changes the filename. Use `<PACKAGE_FILE>` in subsequent commands.

## Verify the result

Confirm that:

- the packaging command exited successfully;
- the output `.wgt` exists and is non-empty;
- the intended certificate profile was active or passed with `-s`;
- the distributor certificate includes the intended target TV; and
- the package was rebuilt after any certificate-profile or source change.

The package is a ZIP-based archive. Listing its entries can help confirm that
signature files and the application payload exist without extracting secrets:

```sh
unzip -l <PACKAGE_FILE>
```

Typical signed Web packages contain `author-signature.xml` and
`signature1.xml`. Their presence is useful evidence, but the installation test
on the authorized target remains the decisive validation.

## Permit installation

After connecting the TV, authorize developer application installation using one
of Samsung's supported methods:

- in Tizen Studio Device Manager, right-click the connected TV and choose
  **Permit to install applications**; or
- run the Tizen CLI command with the target reported by `sdb devices`:

```sh
tizen install-permit -t <TV_TARGET>
```

The upstream Jellyfin guide also documents a lower-level `sdb push` method for
certificate metadata. Prefer Device Manager or `tizen install-permit` because
they avoid embedding a local certificate path in reusable documentation.

## When the target device or profile changes

If you create a new Samsung certificate, change the active profile, renew a
certificate, or add a different target TV:

1. verify the intended TV is authorized by the distributor certificate;
2. rebuild the `.wgt` with that profile;
3. permit installation on the connected target again if required; and
4. reinstall and perform the runtime validation.

Do not assume an existing `.wgt` was signed again merely because the active
profile changed in Certificate Manager.

## Never commit

Do not commit:

- `.p12`, `.pfx`, `.pem`, `.key`, `.crt`, or locally exported certificate files;
- `profiles.xml` or certificate-manager metadata;
- certificate passwords or recovery notes;
- Samsung account information;
- TV DUIDs, serial numbers, target names, or network addresses; or
- signed packages created for a particular private test environment unless a
  separate public release process has explicitly reviewed them.

See [Security](SECURITY.md) for the pre-commit review.

## References

- [Samsung: Creating Certificates](https://developer.samsung.com/smarttv/develop/getting-started/setting-up-sdk/creating-certificates.html)
- [Samsung: Command Line Interface](https://developer.samsung.com/smarttv/develop/getting-started/using-sdk/command-line-interface.html)
- [Jellyfin for Tizen: Build and Deployment](https://github.com/jellyfin/jellyfin-tizen)
