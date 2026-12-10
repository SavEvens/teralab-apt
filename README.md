# TeraLab APT Repository

Official APT repository for [TeraLab](https://github.com/SavEvens/TeraLab) on
Debian 13 (Trixie), amd64. The repository is signed with the TeraLab APT
signing key (fingerprint `FBB86301 EAC64BA4 F362EE89 260AB317 ED144E2B`).

Two suites are published from the same repository:

| Suite (codename) | Contents |
| --- | --- |
| `trixie` (stable) | Final releases. Live and signed, but intentionally empty until the v1.6.0 final release. |
| `trixie-prerelease` (prerelease) | Release candidates. Currently hosts `v1.6.0-rc1` (`teralab 1.6.0~rc1-1`). |

## Installation

```bash
# 1. Install the signing keyring
sudo install -D -m 0644 <(curl -fsSL https://savevens.github.io/teralab-apt/teralab-archive-keyring.gpg) \
  /etc/apt/keyrings/teralab-archive-keyring.gpg

# Optionally verify the key fingerprint:
gpg --show-keys /etc/apt/keyrings/teralab-archive-keyring.gpg
# Expected: FBB86301EAC64BA4F362EE89260AB317ED144E2B

# 2a. Prerelease suite (v1.6.0-rc1 today)
echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/teralab-archive-keyring.gpg] https://savevens.github.io/teralab-apt/ trixie-prerelease main" \
  | sudo tee /etc/apt/sources.list.d/teralab.list

# 2b. Stable suite (once v1.6.0 final ships) — use this instead of 2a:
# echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/teralab-archive-keyring.gpg] https://savevens.github.io/teralab-apt/ trixie main" \
#   | sudo tee /etc/apt/sources.list.d/teralab.list

# 3. Install
sudo apt-get update
sudo apt-get install teralab
```

The stable suite (`trixie`) is already live and signed but contains no
packages yet: `apt-get update` succeeds and `apt-cache policy teralab`
shows no candidate from it. The prerelease suite currently offers
`teralab 1.6.0~rc1-1`.

### Switching from prerelease to stable

When the final release ships, replace `trixie-prerelease` with `trixie` in
`/etc/apt/sources.list.d/teralab.list`, then `apt-get update` and
`apt-get install teralab` again. (`~rc1` sorts before the final version, so
enabling both lines at once is also safe — APT will prefer the final.)

> **Before upgrading to the rc:** stop running labs and back up
> `/etc/teralab` and `/var/lib/teralab`. See the ⚠️ “Before upgrading”
> section of the [v1.6.0-rc1 release notes](https://github.com/SavEvens/TeraLab/releases/tag/v1.6.0-rc1).

### Removing the repository

```bash
sudo rm /etc/apt/sources.list.d/teralab.list /etc/apt/keyrings/teralab-archive-keyring.gpg
sudo apt-get update
```

## How publishing works (maintainers)

- Releases are published in [SavEvens/TeraLab](https://github.com/SavEvens/TeraLab).
  Supported tags: `vMAJOR.MINOR.PATCH` (stable) and
  `vMAJOR.MINOR.PATCH-rcN` (prerelease).
- Publishing is triggered automatically by TeraLab's **Publish release**
  workflow in [SavEvens/TeraLab](https://github.com/SavEvens/TeraLab):
  running it with a tag un-drafts the GitHub release and sends a
  `teralab-release-published` `repository_dispatch` with
  `client_payload.tag` to this repository, which the publish workflow
  above accepts. As a fallback, run **Publish TeraLab APT Repository**
  (`workflow_dispatch`, tag input) here directly, or send the
  `repository_dispatch` by hand.
- Routing is automatic and fail-closed: the GitHub release’s prerelease
  flag decides the suite, and the tag shape must agree
  (`scripts/deb-version.sh`). An rc can never land in stable.

  | Tag | GitHub flag | Suite | Codename | Debian version |
  | --- | --- | --- | --- | --- |
  | `v1.6.0` | not prerelease | `stable` | `trixie` | `1.6.0-1` |
  | `v1.6.0-rc1` | prerelease | `prerelease` | `trixie-prerelease` | `1.6.0~rc1-1` |

- The workflow downloads the `.deb` + `.sha256` from the TeraLab release,
  verifies checksum/package/version, imports it into
  [reprepro](https://mirror.git.debian.org/reprepro/) in the persistent
  `apt-state` branch (`state/`), re-exports and re-signs **all** suites,
  commits the state, and deploys `dists/` + `pool/` + keyring + `index.html`
  to GitHub Pages.
- `conf/distributions` in this repo is the source of truth for suites; the
  workflow copies it into `apt-state` and substitutes the signing key ID
  for the `SignWith: yes` placeholder. Note the publish workflow checks out
  config from `main`, so suite changes must merge to `main` before dispatch.
- Run **Validate APT Repository** before publishing: it unit-tests the
  tag/version/suite mapping and builds a disposable two-suite repository
  (stable empty, prerelease holding a dummy rc package) signed with the
  real key, verifying both signatures and APT client behaviour.
- Rollback: revert the bad commit on the `apt-state` branch and redeploy
  the previous `dists/`/`pool/` state via Pages.
