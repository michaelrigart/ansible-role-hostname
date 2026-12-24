# Modernize the hostname role: implementation plan

> Run by the line's own session, task by task: the tasks are small and build on each other.

**Status:** Implemented — https://github.com/michaelrigart/ansible-role-hostname/pull/1
**Spec:** `docs/superpowers/specs/2026-12-24-modernize-design.md`
**Goal:** a role that is lint-clean on ansible-core 2.21, tests its own checkout and has CI, with
its variable and behaviour unchanged.

## Global constraints

- `hostname_custom_name`, its default (`inventory_hostname_short`) and the `configuration` tag stay.
- Versions: ansible-core 2.21.7, ansible-lint 26.11.1, cryptography 50.0.2, actions/checkout v7.0.1
  (commit `3d3c42e5aac5ba805825da76410c181273ba90b1`).
- No lint skip rule, no `noqa`. No dependency beyond those four.
- Files: `tasks/`, `meta/`, `tests/`, `README.md`, `.ansible-lint`, `.github/workflows/ci.yml` and
  `docs/superpowers/` only.
- "Lint" and "syntax check" below mean the commands of done-when 2, run with the versions above.

## Review focus

- A checkout in a folder with another name: the test playbook must load the role from that folder.
  Pinned in task 1, step 4.
- A fully qualified `hostname_custom_name`: stored unchanged, not shortened. Pinned in task 4.
- A fully qualified inventory name without a custom name: only the short part is used. Pinned in
  task 2, the default-name step.
- Check mode: reports the change and does not make it. Pinned in task 4.
- A deprecated module in the role: both commands exit 0, so only the output check catches it. Pinned
  in task 2, step 3.

## Task 1: lint-clean role that tests its own checkout

**Depends on:** nothing.
**Files:** modify `tasks/main.yml`, `meta/main.yml`, `tests/test.yml`; create `.ansible-lint`.

- [x] **Step 1.** Create `.ansible-lint` with `profile: production`, `strict: true`,
  `offline: true`.
- [x] **Step 2.** Run lint. Expected: exit 2, the 7 errors and 1 warning the spec lists. Run the
  playbook with `--list-tasks`. Expected: the role is `../../ansible-role-hostname`.
- [x] **Step 3.** Change the files:
  - `tasks/main.yml`: task `Set machine hostname`, module `ansible.builtin.hostname`, name
    `"{{ hostname_custom_name | default(inventory_hostname_short) }}"`.
  - `meta/main.yml`: `min_ansible_version: "2.21"`; `galaxy_tags` for `categories`; platforms Ubuntu
    `noble`, `resolute`; Debian `trixie`; EL `"9"`, `"10"`; Fedora `"44"`; no trailing blank lines.
  - `tests/test.yml`: play `Test the hostname role`, `hosts: all`, `become: true`, and the one role
    `"{{ playbook_dir | dirname }}"`.
- [x] **Step 4.** Run lint and the syntax check. Expected: both exit 0 and print no deprecation. Run
  `--list-tasks`. Expected: `Set machine hostname`, which only this checkout's role has.
- [x] **Step 5.** Commit: `Update the role to current Ansible syntax and metadata`.

## Task 2: CI workflow

**Depends on:** task 1 (runs its test playbook and lint configuration).
**Files:** create `.github/workflows/ci.yml`.

- [x] **Step 1.** Write the workflow: name `CI`, trigger `pull_request`, `permissions: contents:
  read`, one job on `ubuntu-24.04` whose default shell is `bash` (so `pipefail` holds), and these
  steps:
  1. Checkout, pinned by the commit id with the version as comment, `persist-credentials: false`.
  2. Install the three packages at their versions in a virtual environment under `$RUNNER_TEMP`, and
     add its `bin` to `$GITHUB_PATH`.
  3. Syntax check with stdout and stderr (`2>&1`, where Ansible prints warnings) through `tee` to a
     log, then `! grep -i deprecat <log>` as the last command.
  4. `ansible-lint` in the same form.
  5. Default name: `ansible-playbook -i web01.example.com, -c local tests/test.yml`, then `hostname`
     and `/etc/hostname` must both be `web01`.
  6. Custom name: the same with `-e hostname_custom_name=role-test`, both must be `role-test`; a
     second run must report `changed=0` and `failed=0`.
- [x] **Step 2.** Run lint. Expected: exit 0. It reads the workflow as plain YAML only, so check the
  file once by hand against GitHub's workflow schema too, with `check-jsonschema --builtin-schema
  vendor.github-workflows`. The PR's own run is the final proof.
- [x] **Step 3.** Revert checks, each on a scratch copy and never in the checkout. Take the commands
  from the workflow file, so what is tested is what CI runs. Steps 5 and 6 change the hostname of
  the machine they run on, so they run only inside a disposable Ubuntu 24.04 systemd container,
  never on the Mac. Unmount Docker's `/etc/hostname` in it first: `hostnamectl` cannot replace a
  mounted file. "Step" below is a workflow step:

  | Copy | Must fail | Through |
  |---|---|---|
  | an `ansible.builtin.apt_key` task added | step 3 | the deprecation condition (the command exits 0) |
  | the `origin/master` version of `tasks/main.yml` | step 4 | the exit code of `ansible-lint` |
  | unchanged, but with cryptography 51.0.1 | step 4 | the deprecation condition (the command exits 0) |
  | the default changed to `inventory_hostname` | step 5 | the name comparison |
  | `hostname_custom_name` ignored | step 6 | the name comparison; step 5 still passes |
  | a task that always reports a change | step 6 | the second run's recap |
  | unchanged | none | steps 3 to 6 pass |

- [x] **Step 4.** Commit: `Run the syntax check, lint and the role itself on every PR`.

## Task 3: README

**Depends on:** task 1 (names its versions and platforms).
**Files:** modify `README.md`.

- [x] **Step 1.** Add a Requirements section: ansible-core 2.21 or later, the systems from
  `meta/main.yml`, and one line that the role's variable and behaviour are unchanged.
- [x] **Step 2.** Write the example with one key per line: a named play, `hosts: servers`, and role
  `MichaelRigart.hostname` with `become: true` and `hostname_custom_name: custom-name`. The old
  example's `custom_name` fails on systemd, which rejects an underscore; say so at the variable.
- [x] **Step 3.** Syntax-check that example against a scratch roles path in which
  `MichaelRigart.hostname` links to this checkout. Expected: exit 0.
- [x] **Step 4.** Commit: `Document the supported Ansible version and systems`.

## Task 4: prove it on every listed system, then finish

**Depends on:** tasks 1 to 3.

- [x] **Step 1.** In a systemd container for each of Ubuntu 24.04 and 26.04, Debian 13, AlmaLinux 9
  and 10, and Fedora 44, from the finished branch, with Docker's `/etc/hostname` unmounted first,
  in this order:
  - workflow step 5, then the same default-name run again: it reports `changed=0`;
  - workflow step 6;
  - `hostname_custom_name=web02.example.com`: live and stored name are exactly that, and a second
    run reports `changed=0`;
  - `--check` with another name: reports `changed=1` and leaves both names alone.
- [x] **Step 2.** On Ubuntu 24.04, show that the checks of step 1 can fail, each on a scratch copy:
  a task that always reports a change only while `hostname_custom_name` is undefined fails the
  default second run; a role that cuts the custom name at its first dot fails the fully qualified
  check; `check_mode: false` on the task fails the `--check` run.
- [x] **Step 3.** Final whole-branch review and the pre-merge review; fix what they find.
- [x] **Step 4.** Push `feat/modernize`, open the PR against `master` and wait for its CI.
- [x] **Step 5.** Set the spec and this plan to `Implemented` with the PR's link. That commit gets
  its own pre-merge review and CI run.
