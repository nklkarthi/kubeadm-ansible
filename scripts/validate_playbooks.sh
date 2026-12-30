#!/bin/sh
set -eu
repository_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$repository_root"
count=0
for inventory in setup/inventory inventories/pluralsight.ini; do
    for playbook in setup/*.yml setup/cluster/*.yml setup/addons/*.yml setup/security/*.yml setup/hosts/*.yml setup/maintenance/*.yml tests/ci.yml tests/gitops.yml; do
        ansible-playbook -i "$inventory" "$playbook" --syntax-check >/dev/null
        count=$((count + 1))
    done
done
for profile in profiles/certifications/*.yml; do
    inventory=setup/inventory
    case "${profile##*/}" in
        lfcs.yml) inventory=inventories/lfcs.ini ;;
        lfca.yml) inventory=inventories/lfca.ini ;;
        cca.yml) inventory=inventories/cca.ini ;;
    esac
    ansible-playbook -i "$inventory" setup/certification_lab.yml -e "@$profile" --syntax-check >/dev/null
    ansible-playbook -i "$inventory" setup/fresh_certification.yml -e "@$profile" --syntax-check >/dev/null
    ansible-playbook -i "$inventory" setup/validate_profile.yml -e "@$profile" -e certification_fresh_run=true >/dev/null
    count=$((count + 2))
done
for playbook in setup/hosts/ha_lab.yml setup/hosts/ha_cleanup.yml; do
    ansible-playbook -i inventories/ha.ini "$playbook" --syntax-check >/dev/null
    count=$((count + 1))
done
ansible-playbook -i inventories/cca.ini setup/hosts/cca_lab.yml --syntax-check >/dev/null
ansible-playbook -i inventories/mesh.ini setup/kube_cluster.yml -e @profiles/cilium-mesh.yml --syntax-check >/dev/null
count=$((count + 2))
expect_profile_failure() {
    invalid_inventory=$1
    invalid_profile=$2
    expected_message=$3
    shift 3
    if profile_failure_output=$(ansible-playbook -i "$invalid_inventory" setup/validate_profile.yml -e "@$invalid_profile" "$@" 2>&1); then
        printf 'Invalid profile/inventory combination unexpectedly passed: %s %s\n' "$invalid_inventory" "$invalid_profile" >&2
        exit 1
    fi
    case "$profile_failure_output" in
        *"$expected_message"*) ;;
        *) printf 'Profile validation failed for an unexpected reason: %s\n' "$profile_failure_output" >&2; exit 1 ;;
    esac
}
expect_profile_failure inventories/lfcs.ini profiles/certifications/lfca.yml 'Use the dedicated LFCS/LFCA inventory'
expect_profile_failure setup/inventory profiles/certifications/lfcs.yml 'Use the dedicated LFCS/LFCA inventory'
expect_profile_failure inventories/cca.ini profiles/certifications/ckad.yml 'The separate mesh guest belongs'
expect_profile_failure setup/inventory profiles/certifications/cca.yml 'Fresh local CCA runs require' -e certification_fresh_run=true
expect_profile_failure inventories/ha.ini profiles/certifications/ckad.yml 'Use the CKA profile with inventories/ha.ini'
expect_profile_failure setup/inventory profiles/certifications/ckad.yml 'Select known, unique components' -e '{"certification_addons":["monitoring"]}'
expect_profile_failure setup/inventory profiles/certifications/ckad.yml 'Select a profile from profiles/certifications' -e certification=unknown
ansible-playbook -i inventories/ha.ini setup/validate_profile.yml -e @profiles/certifications/cka.yml -e certification_fresh_run=true >/dev/null
ansible-playbook -i inventories/pluralsight.ini setup/validate_profile.yml -e @profiles/certifications/cca.yml >/dev/null
printf '%s\n' '17 fresh-profile contracts, HA/cloud variants and 7 invalid combinations checked'
printf '%s syntax checks passed\n' "$count"
ansible-lint --offline
ansible-playbook -i localhost, -c local tests/validation.yml
