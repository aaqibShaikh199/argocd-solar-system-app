#!/usr/bin/env python3
"""Update a service image tag in the GitOps deployments repository."""

from __future__ import annotations

import argparse
import pathlib
import re
import sys


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--deployments-dir", required=True)
    parser.add_argument("--service", required=True)
    parser.add_argument("--tag", required=True)
    args = parser.parse_args()

    path = (
        pathlib.Path(args.deployments_dir)
        / "manifests"
        / args.service
        / "overlays"
        / "eks"
        / "kustomization.yaml"
    )
    if not path.is_file():
        print(f"Missing kustomization: {path}", file=sys.stderr)
        return 1

    original = path.read_text()
    updated, count = re.subn(
        r'(newTag:\s*")[^"]+(")',
        rf'\g<1>{args.tag}\2',
        original,
        count=1,
    )
    if count != 1:
        print(f"Could not find newTag in {path}", file=sys.stderr)
        return 1

    path.write_text(updated)
    print(f"Updated {args.service} to {args.tag}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
