# Bring the hostname role up to date with ansible-core 2.21

**Status:** Implemented — https://github.com/michaelrigart/ansible-role-hostname/pull/1
**Sign-off:** Michael, 2026-12-24: "I follow your recommendations"
**Date:** 2026-12-24
**Branch:** `feat/modernize`
**Size:** about 90 lines of non-test code, added plus deleted: `tasks/main.yml` (6),
`meta/main.yml` (20), a new `.ansible-lint` (4) and a new `.github/workflows/ci.yml` (60). The
estimate rests on a scratch copy of the first three that passes both checks.

## Summary

The role keeps doing what it does today: it sets the hostname to `hostname_custom_name`, or to the
short inventory name when that is not set. It already works on Ubuntu 24.04 and Debian 13, so no
behaviour changes. The work is current syntax, honest metadata, a test playbook that tests the
checkout it sits in, and CI.

Done when the role is correct on Ubuntu 24.04 and Debian 13, the syntax check and `ansible-lint`
pass without deprecation warnings, and a GitHub Actions workflow runs both on every PR. Michael's
choices: CI also applies the role for real on Ubuntu 24.04, Galaxy lists only systems the role was
tested on, and CI uses the four pinned dependencies below.

## Mandate

- **Goal.** Bring the role up to date with current Ansible (ansible 14.2, ansible-core 2.21) without
  changing its variable or its behaviour.
- **Done when.**
  1. On Ubuntu 24.04 and Debian 13, with systemd running, the role sets the live and the stored
     hostname, for a custom name and for the default name, and a second run reports `changed=0`.
  2. `ansible-playbook -i tests/inventory tests/test.yml --syntax-check` and `ansible-lint` (profile
     `production`, strict) exit 0 on ansible-core 2.21.7, and neither prints a deprecation warning.
  3. `.github/workflows/ci.yml` runs both on every pull request, also applies the role on the
     runner, and is green on this branch's PR.
- **May touch.** This repository only: `tasks/`, `meta/`, `tests/`, `README.md`, `.ansible-lint`,
  `.github/workflows/ci.yml` and `docs/superpowers/`. Not the sibling roles, not `master`.
- **Increments.** One.
- **Dependencies.** CI only; the role itself gets none. Each was looked up at its registry, is the
  project's own package and is more than seven days old.
  - ansible-core 2.21.7 (2026-11-30), https://pypi.org/project/ansible-core/
  - ansible-lint 26.11.1 (2026-11-25), https://pypi.org/project/ansible-lint/
  - cryptography 50.0.2 (2026-09-30), https://pypi.org/project/cryptography/
  - actions/checkout v7.0.1 (2026-07-20), https://github.com/actions/checkout
- **Pre-authorised actions.** None.
- **Decisions I expect to make without you.**
  1. `ansible-lint` reports something new on the real files: I fix the file and add no skip rule.
  2. The runner refuses a hostname change that works in the containers: I adapt how the CI step
     calls the role. The step stays: if the runner cannot do it at all, done-when 3 is not met and
     I report that as the blocker.
  3. The workflow does not start because Actions is switched off for the repository: that is a
     forge setting, so I park it for you and finish the rest.

## What was found

The unchanged role was run with ansible-core 2.21 in systemd containers.

- **Behaviour.** On Ubuntu 24.04 and Debian 13 it sets the live name and `/etc/hostname`, for a
  short and a fully qualified name, and a second run changes nothing. `ansible.builtin.hostname`
  picks `hostnamectl` by itself when systemd runs, so the role needs no `use:` setting.
- **Lint.** `ansible-lint` reports 7 errors and 1 warning: a short module name, task and play names,
  Jinja spacing, a blank line, a path as role name, and `categories` in the metadata.
- **The test playbook tests the wrong code.** It names the role `../../ansible-role-hostname`. In a
  checkout with another folder name that is a different checkout, or nothing.
- **Metadata.** It claims Ansible 2.2 and every version of Ubuntu, Debian, EL and Fedora.
  ansible-core 2.21 cannot manage all of those: Fedora 45 ships Python 3.15, and fact gathering
  fails there before the role runs.

## Design

- **`tasks/main.yml`.** `ansible.builtin.hostname`, a capitalised task name, and spacing in the
  expression. The variable, its default and the `configuration` tag stay.
- **`meta/main.yml`.** `min_ansible_version: "2.21"`, `galaxy_tags` in place of `categories`, and
  these platforms, each tested as in done-when 1: Ubuntu 24.04 (`noble`) and 26.04 (`resolute`),
  Debian 13 (`trixie`), EL 9 and 10 (tested on AlmaLinux) and Fedora 44. Author, company, licence
  and description stay.
- **`tests/test.yml`.** The role is `"{{ playbook_dir | dirname }}"`: the checkout the playbook sits
  in, whatever its folder is called. The play gets a name, and `become: true` moves to the play.
- **`.ansible-lint`.** Profile `production`, `strict` and `offline`, so a local run and CI apply the
  same rules.
- **`.github/workflows/ci.yml`.** One job on `ubuntu-24.04`, on `pull_request`, with read-only
  permissions. The action is pinned by commit id, the packages by version, installed in a virtual
  environment with the runner's own Python 3.12. Its steps:
  1. The syntax check; it also fails when the output mentions a deprecation, because the command
     itself exits 0 on a deprecated module such as `apt_key` and only prints a warning.
  2. `ansible-lint`, with the same extra condition.
  3. Apply the role for an inventory host `web01.example.com` without a custom name, and expect the
     live and stored hostname `web01`.
  4. Apply it with `hostname_custom_name=role-test`, expect that name in both places, then apply it
     again and expect `changed=0`.
- **`README.md`.** The supported Ansible version and systems, and the example in current syntax. It
  says that the role's variable and behaviour did not change.

Changes a user can notice: the stated minimum Ansible version, the shorter list of systems on
Galaxy, and the task's new name in the output. No current OS forces a change in behaviour.

## Approaches

- **Chosen: keep the single task and prove it.** Smallest change, and the module already handles
  every listed system.
- **Molecule with a container per system.** Covers every system in CI, but adds several
  dependencies and a systemd image to maintain for a role of one task.
- **Lint and syntax check only in CI.** The least CI, but it cannot tell a role that works from one
  that only parses.
- **Newest ansible-core (2.22.1) in CI.** The syntax check and lint pass on it, but `ansible-lint`
  26.11.1 itself triggers deprecation warnings there, and the goal names 2.21.

`cryptography` is pinned because ansible-core 2.21 prints a deprecation warning when it loads
version 51. The pin can go once ansible-core no longer does.

## Verification

- Done-when 1: the finished branch, run in systemd containers for each listed system, with the
  results in the PR. Debian 13 is checked this way only; Ubuntu 24.04 also in CI.
- Done-when 2: both commands locally with the pinned versions, and in CI.
- Each CI check must be able to fail. The unchanged role fails the lint step, a deprecated construct
  fails the deprecation condition, and a role with a changed default fails the apply step.

## Risks

- **Hostname changes on a GitHub runner** are only proven once the PR's CI has run. Decision 2
  covers a refusal.
- **The pins age.** Nothing updates them automatically; a later Ansible needs a new change.
- **Containers are not full machines.** Docker mounts `/etc/hostname` from outside, so the check
  unmounts it first. The CI runner is a real virtual machine and has no such mount.

## Out of scope

`/etc/hosts` (the hosts role owns it), publishing to Galaxy, a release tag, and the sibling roles.
