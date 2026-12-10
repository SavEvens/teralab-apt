#!/usr/bin/env bash
# SPDX-License-Identifier: AGPL-3.0-or-later
# Copyright (C) 2026 TeraLab contributors
#
# Map a TeraLab release tag to its Debian package version and APT suite.
# Keep the version mapping in sync with SavEvens/TeraLab
# packaging/teralab/build-deb.sh: strip a leading "v", the first "-" becomes
# "~", and "-1" is appended as the revision, so v1.6.0-rc1 becomes
# 1.6.0~rc1-1 and v1.6.0 becomes 1.6.0-1. The "~" is load-bearing: it makes
# every prerelease sort before the final release of the same version.
set -euo pipefail

usage() {
	cat >&2 <<'EOF'
Usage:
  deb-version.sh version <tag>                        print Debian version
  deb-version.sh suite <tag> <true|false>             print SUITE=.. CODENAME=..
                                                      (second arg: isPrerelease)
Tags must match vMAJOR.MINOR.PATCH or vMAJOR.MINOR.PATCH-rcN.
EOF
}

fail() {
	printf 'deb-version: %s\n' "$*" >&2
	exit 1
}

[[ $# -ge 2 ]] || { usage; exit 2; }
MODE="$1"
TAG="$2"

[[ "$TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+(-rc[0-9]+)?$ ]] ||
	fail "invalid release tag: $TAG (expected vMAJOR.MINOR.PATCH or vMAJOR.MINOR.PATCH-rcN)"

case "$MODE" in
version)
	DEB_VERSION="${TAG#v}"
	case "$DEB_VERSION" in
	*-*) DEB_VERSION="${DEB_VERSION%%-*}~${DEB_VERSION#*-}-1" ;;
	*) DEB_VERSION="${DEB_VERSION}-1" ;;
	esac
	printf '%s\n' "$DEB_VERSION"
	;;
suite)
	[[ $# -eq 3 ]] || { usage; exit 2; }
	IS_PRERELEASE="$3"
	[[ "$IS_PRERELEASE" == "true" || "$IS_PRERELEASE" == "false" ]] ||
		fail "isPrerelease must be 'true' or 'false', got: $IS_PRERELEASE"
	case "$TAG" in
	*-rc[0-9]*)
		[[ "$IS_PRERELEASE" == "true" ]] ||
			fail "tag $TAG is a release candidate but the GitHub release is not flagged prerelease; refusing to route it"
		printf 'SUITE=prerelease\nCODENAME=trixie-prerelease\n'
		;;
	*)
		[[ "$IS_PRERELEASE" == "false" ]] ||
			fail "tag $TAG is a final release but the GitHub release is flagged prerelease; refusing to route it"
		printf 'SUITE=stable\nCODENAME=trixie\n'
		;;
	esac
	;;
*)
	usage
	exit 2
	;;
esac
