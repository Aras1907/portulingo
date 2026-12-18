#!/bin/sh
# Fresh Fly/Docker volumes are root-owned. Fix ownership as root, then drop to
# the unprivileged "app" user for the server process.
set -e
chown app:app /data
exec setpriv --reuid=app --regid=app --init-groups "$@"
