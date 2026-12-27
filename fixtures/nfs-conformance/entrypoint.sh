#!/bin/sh
set -eu
# Server initialization runs as container root. The downloaded provider and
# Core runner execute only after dropping all privileges.
rpcbind -f >/tmp/rpcbind.log 2>&1 &
rpc_pid=$!
for attempt in $(seq 1 50); do
    if rpcinfo -t 127.0.0.1 100000 2 >/dev/null 2>&1; then break; fi
    sleep 0.1
done
rpcinfo -t 127.0.0.1 100000 2 >/dev/null 2>&1 || exit 31
ganesha.nfsd -F -f /fixture/ganesha.conf -L /tmp/ganesha.log -p /tmp/ganesha.pid >/tmp/ganesha-stdout.log 2>&1 &
ganesha_pid=$!
cleanup() {
    kill "$ganesha_pid" "$rpc_pid" 2>/dev/null || true
}
trap cleanup EXIT
ready=false
for attempt in $(seq 1 100); do
    if ! kill -0 "$ganesha_pid" 2>/dev/null || ! kill -0 "$rpc_pid" 2>/dev/null; then
        break
    fi
    if rpcinfo -t 127.0.0.1 100003 3 >/dev/null 2>&1 &&
       rpcinfo -t 127.0.0.1 100005 3 >/dev/null 2>&1; then
        ready=true
        break
    fi
    sleep 0.1
done
if [ "$ready" != true ]; then
    echo 'Isolated NFSv3 fixture failed to start' >&2
    exit 32
fi
# The source bind mount is read-only and may have restrictive host ownership.
cp /input/provider /tmp/provider
chmod 0555 /tmp/provider
umask 077
printf '%s\n' '{"values":{"server":"127.0.0.1","export":"/nfs"}}' >/tmp/config.json
chown 65534:65534 /tmp/config.json
timeout --kill-after=5s 125s setpriv --reuid=65534 --regid=65534 --clear-groups \
    --bounding-set=-all --inh-caps=-all --ambient-caps=-all --no-new-privs \
    /input/core-runner --binary /tmp/provider --config /tmp/config.json --json
