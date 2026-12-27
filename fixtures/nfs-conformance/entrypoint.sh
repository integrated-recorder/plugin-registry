#!/bin/sh
set -eu
# Server initialization runs as container root. The downloaded provider and
# Core runner execute only after dropping all privileges.
fixture_error() {
    # Only the server-only check can print diagnostics. It has no input
    # mounts, provider binary, test configuration or external connections.
    if [ "${IR_CHECK_SERVER:-}" = 1 ]; then
        tail -n 16 /tmp/*.log >&2 || true
        rpcinfo -p 127.0.0.1 >&2 || true
    fi
    exit "$1"
}
rpcbind -f >/tmp/rpcbind.log 2>&1 &
rpc_pid=$!
for attempt in $(seq 1 50); do
    if rpcinfo -p 127.0.0.1 >/dev/null 2>&1; then break; fi
    sleep 0.1
done
rpcinfo -p 127.0.0.1 >/dev/null 2>&1 || fixture_error 31
cd /tmp
mkdir -p /run/ganesha
ganesha.nfsd -F -f /fixture/ganesha.conf -L STDOUT -N NIV_INFO -p /run/ganesha/ganesha.pid >/tmp/ganesha.log 2>&1 &
ganesha_pid=$!
cleanup() {
    kill "$ganesha_pid" "$rpc_pid" 2>/dev/null || true
}
trap cleanup EXIT
ready=false
for attempt in $(seq 1 100); do
    # A daemon can drop to another UID. With CAP_KILL removed, signal
    # permission is not an indication of health. Test the protocols directly.
    if rpcinfo -t 127.0.0.1 100003 3 >/dev/null 2>&1 &&
       rpcinfo -t 127.0.0.1 100005 3 >/dev/null 2>&1; then
        ready=true
        break
    fi
    sleep 0.1
done
if [ "$ready" != true ]; then
    echo 'Isolated NFSv3 fixture failed to start' >&2
    if [ ! -d "/proc/$ganesha_pid" ]; then
        wait "$ganesha_pid" || echo "Ganesha exited with $?" >&2
    fi
    fixture_error 32
fi
if [ "${IR_CHECK_SERVER:-}" = 1 ]; then
    echo 'NFSv3 and mountd are ready on the isolated loopback server'
    exit 0
fi
# The source bind mount is read-only and may have restrictive host ownership.
cp /input/provider /tmp/provider || exit 33
chmod 0555 /tmp/provider || exit 34
umask 077
printf '%s\n' '{"values":{"server":"127.0.0.1","export":"/nfs"}}' >/tmp/config.json
chown 65534:65534 /tmp/config.json || exit 35
setpriv --reuid=65534 --regid=65534 --clear-groups \
    --bounding-set=-all --inh-caps=-all --ambient-caps=-all --no-new-privs \
    sh -ec 'test -x /input/core-runner && test -r /tmp/config.json && test -x /tmp/provider' || exit 36
timeout --kill-after=5s 125s setpriv --reuid=65534 --regid=65534 --clear-groups \
    --bounding-set=-all --inh-caps=-all --ambient-caps=-all --no-new-privs \
    /input/core-runner --binary /tmp/provider --config /tmp/config.json --json
