#!/usr/bin/env bash
# Checks each Terraform root at the lowest versions its constraints allow, the
# versions a consumer pinning the floor would get, while the rest of CI uses
# the newest. Run from the repository root.
#
#   terraform-lower-bounds.sh validate   init and validate every root
#   terraform-lower-bounds.sh test       run the roots' terraform tests
#
# Each provider is pinned to the highest of the ">=" floors the root and the
# runner-fleet module declare (the lowest version both accept), through an
# override file in a scratch copy, so the repository is never changed. The
# Terraform binary is whichever is on PATH: CI installs the required_version
# floor for `validate`, and for `test` the lowest release that runs these
# tests (mock_provider and override_resource arrived in 1.7, and 1.7.0 crashes
# on the example's test-level variables). A floor that no longer holds fails
# here, and is raised in the versions files.
set -euo pipefail

mode=${1:?usage: terraform-lower-bounds.sh validate|test}
module=terraform/modules/runner-fleet
roots=("${module}" terraform/examples/eks terraform/e2e/kind)

floor() { # file provider: the version after ">=" in that provider's block
  awk -v p="hashicorp/$2" '
    $1 == "source" && $3 == "\"" p "\"" { found = 1; next }
    found && $1 == "version" {
      if (match($0, />= *[0-9.]+/)) { v = substr($0, RSTART, RLENGTH); sub(/>= */, "", v); print v }
      exit
    }' "$1"
}
semver() { local v=$1; while [ "$(tr -cd . <<<"${v}" | wc -c)" -lt 2 ]; do v=${v}.0; done; echo "${v}"; }
highest() { printf '%s\n' "$@" | grep . | sort -V | tail -1; }

work=$(mktemp -d)
trap 'rm -rf "${work}"' EXIT
# sed, not head: head exits after one line, and under pipefail the SIGPIPE that
# terraform gets writing its upgrade notice would fail the script.
terraform version | sed -n 1p

for root in "${roots[@]}"; do
  rm -rf "${work}/repo"
  mkdir "${work}/repo"
  # The example's test reads gitops/tenants, beside terraform/.
  cp -r terraform gitops "${work}/repo/"
  dir="${work}/repo/${root}"
  file=$(grep -l required_providers "${dir}"/*.tf | head -1)
  pins=()
  for p in aws kubernetes helm; do
    v=$(highest "$(floor "${file}" "${p}")" "$(floor "${module}/versions.tf" "${p}")")
    [ -n "${v}" ] || { echo "${root}: no >= floor for ${p}"; exit 1; }
    pins+=("${p}=$(semver "${v}")")
  done
  {
    echo 'terraform {'
    echo '  required_providers {'
    for pin in "${pins[@]}"; do
      echo "    ${pin%%=*} = { source = \"hashicorp/${pin%%=*}\", version = \"${pin#*=}\" }"
    done
    echo '  }'
    echo '}'
  } >"${dir}/zz_lower_bounds_override.tf"
  rm -f "${dir}/.terraform.lock.hcl"

  case "${mode}" in
    validate)
      # Terraform below 1.7 cannot parse the tests' mock_provider blocks; a
      # consumer of the module never loads them, so leave them out here.
      rm -rf "${dir}/tests"
      echo "::group::${root} at ${pins[*]}: validate"
      terraform -chdir="${dir}" init -backend=false -input=false -no-color
      terraform -chdir="${dir}" validate -no-color
      echo "::endgroup::"
      ;;
    test)
      [ -d "${dir}/tests" ] || continue
      echo "::group::${root} at ${pins[*]}: test"
      terraform -chdir="${dir}" init -backend=false -input=false -no-color
      terraform -chdir="${dir}" test -no-color
      echo "::endgroup::"
      ;;
    *) echo "unknown mode ${mode}"; exit 2 ;;
  esac
done
