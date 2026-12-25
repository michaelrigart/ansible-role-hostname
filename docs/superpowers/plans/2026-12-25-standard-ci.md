# Standard CI for the hostname role

> Run by the line's own session, task by task: the tasks are small and build on each other.

**Goal:** the hostname role runs the standard CI on Ubuntu 24.04 and Debian 13, in a container with
systemd, and is ready to publish from a tag.

**Spec:** [One standard CI and Galaxy release for the 26 roles](https://github.com/michaelrigart/ansible-role-aliases/blob/main/docs/superpowers/specs/2026-12-25-standard-ci-design.md),
in `michaelrigart/ansible-role-aliases`, signed in `609a894b6ab9e0be755699931f11b58093425dab`; step 2

**Status:** Implemented by the pull request from `feat/standard-ci`; Task 5, steps 2 to 4, run on that pull request

## What is special here

- Today the role changes the hostname of the runner itself. Now it changes that of a container, started
  with `--privileged`: systemd, `hostnamectl` and unmounting need it.
- Docker mounts `/etc/hostname` from outside, and `hostnamectl` cannot replace a mounted file. The test
  unmounts it first.
- Without a running systemd, Ansible's module writes only `/etc/hostname` and the live name stays. The test
  checks systemd first, so that such a failure names its cause.

## Global constraints

- `.github/workflows/ci.yml`, `tests/lint.sh` and `.ansible-lint` equal those of aliases, byte for byte.
- `tests/requirements.txt`: `ansible-core==2.21.7`, `ansible-lint==26.11.1`, `cryptography==50.0.2`.
  No other dependency; the tests need no collection.
- `tasks/main.yml` does not change. No tag is pushed.
- The role tests run on GitHub, on the pull request. Locally only checks without a container run:
  `tests/lint.sh`, shell syntax and metadata. The local runs under Task 2 date from before this rule.
- The container and the image have `hostname` in their name.

## Review focus

1. systemd does not start in the container: the test fails and says so.
2. A check that fails inside the container: `tests/run.sh` exits non-zero and removes the container.
3. A check of the old workflow that is missing in the new files (table below).

## Task 1: Lint

**Depends on:** nothing
**Files:** create `tests/lint.sh`, `tests/requirements.txt`; `.ansible-lint` already equals the one of aliases

- [x] **Step 1:** Copy `tests/lint.sh` from aliases, with its executable bit, and write
  `tests/requirements.txt`.
- [x] **Step 2:** In a virtual environment with those requirements, `tests/lint.sh` exits 0. With a task
  without a name in `tasks/main.yml` it fails; restore it.
- [x] **Step 3:** Commit: `Lint the role with the shared script`

## Task 2: The role in a container with systemd

**Depends on:** Task 1 (`tests/requirements.txt`)
**Files:** create `tests/Dockerfile`, `tests/run.sh`, `tests/cases.sh`

- [x] **Step 1:** `tests/Dockerfile`, on the image given as `IMAGE`: `dbus`, `hostname`, `python3-venv` and
  `systemd-sysv`, ansible-core in `/opt/ansible` with `tests/requirements.txt` as pip's constraints file,
  so cryptography has its pinned version too, and `/sbin/init` as command.
- [x] **Step 2:** `tests/run.sh <image>`: builds that image, starts it with `--privileged`, its own cgroup
  namespace, tmpfs on `/run` and `/tmp` and the role read-only at `/role`, runs `/role/tests/cases.sh` in
  it, and removes the container it created in every case, never another one. Without an image: usage,
  exit 1.
- [x] **Step 3:** `tests/cases.sh`:
  1. waits at most 60 seconds for systemd and fails unless its state is `running` or `degraded`;
  2. unmounts `/etc/hostname`;
  3. applies `tests/test.yml` for `web01.example.com` without a custom name: `hostname` and
     `/etc/hostname` are `web01`;
  4. applies it with `hostname_custom_name=role-test`: both are `role-test`;
  5. applies it again: `changed=0` and `failed=0`.
- [x] **Step 4:** `tests/run.sh` ends with `PASS` for `ubuntu:24.04` and for `debian:13`.
- [x] **Step 5:** Each of these makes `tests/run.sh` exit non-zero through the check named, and is then
  restored: the default changed to `inventory_hostname` (default name); `hostname_custom_name` ignored
  (custom name); a task that always reports a change (second run); `sleep infinity` for `/sbin/init`
  (systemd). No container is left behind.
- [x] **Step 6:** `tests/lint.sh` passes. Commit: `Test the role in a container with systemd`

## Task 3: The workflow

**Depends on:** Tasks 1 and 2 (it calls both scripts)
**Files:** replace `.github/workflows/ci.yml`

- [x] **Step 1:** Copy it from aliases. `git hash-object` gives one id for each of the three shared files.
- [x] **Step 2:** `tests/lint.sh` passes. Commit: `Run the standard CI and publish from a version tag`

## Task 4: Metadata and README

**Depends on:** nothing
**Files:** modify `meta/main.yml`, `README.md`

- [x] **Step 1:** `namespace: michaelrigart` as the first key of `galaxy_info`, and
  `michaelrigart.hostname` in the README's example. `MichaelRigart.` is left nowhere in `README.md`,
  `meta` or `tests`.
- [x] **Step 2:** Galaxy's importer 0.4.45, in scratch, loads the role: name `hostname`, namespace
  `michaelrigart`, no error.
- [x] **Step 3:** `tests/lint.sh` passes. Commit: `Publish under the michaelrigart namespace`

## Task 5: On GitHub

**Depends on:** Tasks 1 to 4

- [x] **Step 1:** Early proof of systemd on GitHub's runners, before the final review: push the branch with
  one extra commit that also starts the workflow on pushes to `feat/standard-ci`. Both `role` jobs are
  green. Then put the remote branch back on the real head with `--force-with-lease`.
- [ ] **Step 2:** Compare the shared files with aliases again, then the final review and the pre-merge review.
- [ ] **Step 3:** Open the PR, with the table below and a link to the spec. `lint`, both `role` jobs and
  `ci` are green; `publish` is skipped.
- [ ] **Step 4:** The PR holds until the `publish` job of aliases `v1.0.0` is green and the shared files
  still equal those on its `main`.

## Old and new

| Today | Where it runs now |
|---|---|
| Syntax check of `tests/test.yml`, without a deprecation warning | `tests/lint.sh`, every playbook in `tests/` |
| `ansible-lint`, `production`, strict, offline, without a deprecation warning | `tests/lint.sh`, the same settings |
| Ubuntu 24.04, on the runner itself | Ubuntu 24.04, in a container with systemd |
| no Debian | Debian 13, in a container with systemd |
| Default name: `hostname` and `/etc/hostname` are `web01` | `tests/cases.sh`, on both systems |
| Custom name: both are `role-test` | `tests/cases.sh`, on both systems |
| Second run: `changed=0`, `failed=0` | `tests/cases.sh`, on both systems |
| On pull requests | the same, and on pushes to `main` and version tags |
