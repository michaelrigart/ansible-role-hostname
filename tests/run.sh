#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [ $# -ne 1 ]; then
  echo 'usage: tests/run.sh <image>' >&2
  exit 1
fi

image=ansible-role-hostname-test:${1//[:\/]/-}

docker build --quiet --build-arg "IMAGE=$1" --tag "$image" tests
container=$(docker create --name "ansible-role-hostname-test-$$" --privileged --cgroupns private \
  --tmpfs /run --tmpfs /tmp --volume "$PWD:/role:ro" "$image")
trap 'docker rm --force "$container" >/dev/null' EXIT

docker start "$container"
docker exec "$container" /role/tests/cases.sh
