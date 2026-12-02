#!/usr/bin/env bash
# Checks the GitOps e2e's second leg, which runs the oldest Kubernetes minor
# EKS still has in standard support on kind (see the gitops-e2e job in
# .github/workflows/ci.yml):
#
#   - its node_image must be the image kind's release notes publish for that
#     minor, for the kind version the pinned helm/kind-action installs. kind
#     builds node images per release, so when Dependabot moves kind-action to
#     a new kind, this fails on that pull request and names the image to pin;
#     upstream.yml cannot propose it, since a workflow token may not edit a
#     workflow;
#   - its standard_support_ends date: from 30 days before it, this warns that
#     the leg is due to move to the next minor. With FAIL_WHEN_DUE=1, as the
#     weekly upstream.yml run sets it, it fails from that date on, so the move
#     is not missed. Pull requests only see the warning.
#
# Run from the repository root with GH_TOKEN set.
set -euo pipefail

ci=.github/workflows/ci.yml

one() { # description, then the matches on stdin: exactly one is required
  local got
  got=$(sort -u)
  if [ -z "${got}" ] || [ "$(wc -l <<<"${got}")" != 1 ]; then
    echo "expected one ${1}, found: '${got}'" >&2
    return 1
  fi
  echo "${got}"
}

ref=$(grep -rhoE 'helm/kind-action@[0-9a-f]{40}' .github/workflows | one "helm/kind-action commit across the workflows")
ref=${ref#*@}
kind=$(gh api -H 'Accept: application/vnd.github.raw' "repos/helm/kind-action/contents/action.yml?ref=${ref}" |
  awk '/^  version:/ { f = 1 } f && $1 == "default:" { gsub(/"/, "", $2); print $2; exit }')
[[ "${kind}" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "no default kind version in helm/kind-action@${ref}: '${kind}'" >&2; exit 1; }

minor=$(grep -oE '^ +- kubernetes: "[0-9]+\.[0-9]+"' "${ci}" | grep -oE '[0-9]+\.[0-9]+' | one "pinned Kubernetes minor in ${ci}")
pinned=$(grep -oE 'node_image: kindest/node:[^ ]+' "${ci}" | cut -d' ' -f2 | one "kindest/node pin in ${ci}")
ends=$(grep -oE 'standard_support_ends: "[0-9]{4}-[0-9]{2}-[0-9]{2}"' "${ci}" | grep -oE '[0-9-]{10}' | one "standard_support_ends in ${ci}")

published=$(gh api "repos/kubernetes-sigs/kind/releases/tags/${kind}" --jq .body |
  grep -oE "kindest/node:v${minor//./\\.}\.[0-9]+@sha256:[0-9a-f]{64}" | sort -uV | tail -1) || true
echo "kind ${kind} (helm/kind-action@${ref:0:7}), Kubernetes ${minor}: pinned ${pinned}, published ${published:-none}"
if [ -z "${published}" ]; then
  echo "::error::kind ${kind}'s release notes publish no ${minor} node image: https://github.com/kubernetes-sigs/kind/releases/tag/${kind}"
  exit 1
fi
if [ "${pinned}" != "${published}" ]; then
  echo "::error file=${ci}::kind ${kind} publishes ${published} for Kubernetes ${minor}; set the gitops-e2e leg's node_image to it"
  exit 1
fi

today=$(date -u +%F)
warn_from=$(date -u -d "${ends} - 30 days" +%F)
if [[ ! "${today}" < "${ends}" ]]; then
  echo "::warning file=${ci}::EKS standard support for ${minor} ended ${ends}: move the gitops-e2e leg to the next minor, and rename its required check in the main ruleset when that merges"
  [ "${FAIL_WHEN_DUE:-0}" = 1 ] && exit 1
elif [[ ! "${today}" < "${warn_from}" ]]; then
  echo "::warning file=${ci}::EKS standard support for ${minor} ends ${ends}: the gitops-e2e leg moves to the next minor then"
fi
exit 0
