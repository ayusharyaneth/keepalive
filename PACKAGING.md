# keepalive Debian Packaging and Launchpad PPA Guide

This document explains how to build, sign, and upload the keepalive package
to a Launchpad PPA for Ubuntu distribution.

## Prerequisites

```bash
sudo apt update
sudo apt install debhelper devscripts dput gnupg
```

## Package Layout

The Debian source produces an architecture-independent package:

```
keepalive_<version>_all.deb
```

The package installs the following files:

| Path | Description |
|------|-------------|
| `/usr/bin/keepalive` | Management CLI |
| `/usr/bin/keepalive-heartbeat` | Heartbeat engine |
| `/usr/bin/keepalive-workload` | Workload generator |
| `/usr/share/man/man1/keepalive.1.gz` | CLI man page |
| `/usr/share/man/man1/keepalive-heartbeat.1.gz` | Heartbeat engine man page |
| `/usr/share/man/man1/keepalive-workload.1.gz` | Workload engine man page |

## Building a Local Binary .deb

```bash
# 1. Ensure packaging dependencies are installed
sudo apt install debhelper devscripts

# 2. Build the source package
debuild -S -sa

# 3. The source changes file will be at ../keepalive_1.0.0_source.changes
#    The binary .deb will be at ../keepalive_1.0.0_all.deb
```

## Creating a Debian Source Package

```bash
debuild -S -sa
```

This creates three files:

- `keepalive_1.0.0.dsc` — source description
- `keepalive_1.0.0.tar.gz` — source tarball (empty for native packages)
- `keepalive_1.0.0_all.deb` — architecture-independent binary package

**Note:** Since keepalive is a native-package-style project, the source format
is `3.0 (native)`, meaning the source and binary are closely coupled.

## Signing a Source Package

```bash
# Replace <YOUR_GPG_KEY_ID> with your actual GPG key ID
debuild -S -sa -k<YOUR_GPG_KEY_ID>
```

The `-k` flag signs the source upload with your GPG key. This produces:

- `keepalive_1.0.0.dsc` (signed)
- `keepalive_1.0.0.tar.gz` (or `.orig.tar.gz` for non-native)
- `keepalive_1.0.0_all.deb` (unsigned binary, but integrity verified via .dsc)

## Uploading to Launchpad

```bash
# Upload the signed source changes file to your PPA
dput ppa:OWNER/keepalive ../keepalive_1.0.0_source.changes
```

Replace `OWNER` with your Launchpad username. The package name in the PPA
must be `keepalive`.

## Full Release Workflow

### 1. Building a local binary .deb

```bash
sudo apt install debhelper devscripts
debuild -S -sa
dput ppa:OWNER/keepalive ../keepalive_1.0.0_source.changes
```

Wait for Launchpad to finish building the binary package (usually 1-10 minutes
for an architecture-independent package).

### 2. Creating a Debian source package

```bash
debuild -S -sa
```

The source package is ready for upload. Verify with:

```bash
dscdlint ../keepalive_1.0.0.dsc  # if available
```

### 3. Signing a source package

```bash
debuild -S -sa -k<YOUR_GPG_KEY_ID>
```

### 4. Uploading it to Launchpad

```bash
dput ppa:OWNER/keepalive ../keepalive_1.0.0_source.changes
```

### 5. Waiting for Launchpad to build

Launchpad automatically builds the architecture-independent binary package.
Monitor the build status at:
https://launchpad.net/~/OWNER/+archive/+packages/keepalive

### 6. Installing the published package

Once the build finishes, users can install with:

```bash
sudo add-apt-repository ppa:OWNER/keepalive
sudo apt update
sudo apt install keepalive
```

The package installs scripts under `/usr/bin/`. The heartbeat still runs as
the user and keeps its log in `~/.local/state/keepalive`, so start it with:

```bash
keepalive start
```

## Packaging Conventions Used

### debian/control

- `Architecture: all` — the package is architecture-independent
- `Build-Depends: debhelper (>= 11)` — only build-time dependency
- No runtime dependencies (keepalive is root-free at runtime)

### debian/install

- Lists all files installed by the package
- Uses dh_installdh for man page handling
- No daemon scripts or init system integration

### debian/rules

- Standard `dh` build system with no custom overrides
- `%: dh $@` — standard debhelper call

### debian/source/format

- `3.0 (native)` — source and binary are the same package
- No upstream tarball needed

### Versioning

- Follows semantic versioning: `MAJOR.MINOR.PATCH`
- Changelog entries use `dch --local "description"` for local builds
- Distribution entries use `dch --dist unstable` for source uploads

### Post-install behavior

- The Debian post-install script does NOT automatically start the heartbeat
- The user must explicitly run `keepalive start` after package installation
- This respects the per-user execution model

## Troubleshooting

### Common packaging issues

1. **`debuild: fatal error: changelog entry is necessary`**
   - Add an entry to debian/changelog: `dch "description"`

2. **`dpkg-buildpackage: error: sign option requires a secret key`**
   - Generate a GPG key: `gpg --full-generate-key`
   - Sign with: `debuild -S -sa -k<KEY_ID>`

3. **`dput: failed to authenticate`**
   - Ensure your GPG key is uploaded to Launchpad
   - Add your key: `gpg --send-keys <KEY_ID>` to keyserver

4. **Package installed but `keepalive: command not found`**
   - The package installs to `/usr/bin/`, ensure `/usr/bin` is on your PATH
   - Or start with full path: `/usr/local/bin/keepalive start`

5. **lnstagramaintenance mode: building vs. publishing**

   - Building a local `.deb`: `dpkg-buildpackage -us -uc -b`
   - Creating a source package: `debuild -S -sa`
   - Signing: `debuild -S -sa -k<KEY_ID>`
   - Uploading: `dput ppa:OWNER/keepalive ../keepalive_1.0.0_source.changes`
   - Installing published: `sudo apt install keepalive` after PPA builds