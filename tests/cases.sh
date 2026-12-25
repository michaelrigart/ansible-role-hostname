#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

fail() {
  echo "FAIL: $1" >&2
  exit 1
}

apply() {
  /opt/ansible/bin/ansible-playbook -i web01.example.com, -c local tests/test.yml "$@"
}

expect_name() {
  [ "$(hostname)" = "$1" ] || fail "the hostname is $(hostname), not $1"
  [ "$(cat /etc/hostname)" = "$1" ] || fail "/etc/hostname holds $(cat /etc/hostname), not $1"
}

state=$(timeout 60 bash -c '
  until [ -S /run/systemd/private ]; do sleep 1; done
  systemctl is-system-running --wait
') || true
[[ $state == running || $state == degraded ]] || fail "systemd does not run"
umount /etc/hostname

apply || fail "the play failed with the default name"
expect_name web01

apply -e hostname_custom_name=role-test || fail "the play failed with a custom name"
expect_name role-test

second_run=$(apply -e hostname_custom_name=role-test) || fail "the second run failed"
echo "$second_run"
grep -q 'changed=0 .*failed=0' <<<"$second_run" || fail "the second run changed something"
echo PASS
