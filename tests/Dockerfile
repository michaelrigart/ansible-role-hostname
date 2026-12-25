ARG IMAGE
FROM ${IMAGE}
COPY requirements.txt /tmp/requirements.txt
RUN apt-get -qq update \
  && DEBIAN_FRONTEND=noninteractive apt-get -qq install -y --no-install-recommends \
    dbus hostname python3-venv systemd-sysv >/dev/null \
  && python3 -m venv /opt/ansible \
  && /opt/ansible/bin/pip -q install -c /tmp/requirements.txt ansible-core
CMD ["/sbin/init"]
