#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [ $# -ne 1 ]; then
  echo 'usage: tests/run.sh <image>' >&2
  exit 1
fi

image=ansible-role-hostname-test:${1//[:\/]/-}
container=ansible-role-hostname-test-$$

docker build --quiet --build-arg "IMAGE=$1" --tag "$image" tests
trap 'docker rm --force "$container" >/dev/null' EXIT
docker run --detach --name "$container" --privileged --cgroupns private \
  --tmpfs /run --tmpfs /tmp --volume "$PWD:/role:ro" "$image"

docker exec "$container" /role/tests/cases.sh
