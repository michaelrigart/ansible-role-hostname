Ansible Hostname Role
=====================

An ansible role for installing and configuring the hostname.
This role will only set the hostname and will not edit the /etc/hosts file! Use the hosts role to update your hosts file.

Requirements
------------

- ansible-core 2.21 or later.
- A tested system: Ubuntu 24.04 or 26.04, Debian 13, EL 9 or 10 (tested on AlmaLinux), or Fedora 44.

The role's variable and behaviour are the same as in earlier versions.

Role Variables
--------------

```yaml
hostname_custom_name: set a custom hostname. If none specified, the short inventory hostname will be used as default.
```

The name cannot contain an underscore: systemd rejects it and the run fails.

Example Playbook
-------------------------

```yaml
- name: Set the hostname
  hosts: servers
  roles:
    - role: MichaelRigart.hostname
      become: true
      hostname_custom_name: custom-name
```

License
-------

GPLv3

Author Information
------------------

Michaël Rigart <michael@netronix.be>
