# Official NFS provider conformance

The official `nfs` storage provider requires an actual NFSv3 export.
The Core conformance runner accepts a private JSON configuration with
`server` and `export` values. The registry uses the isolated fixture only
for `https://github.com/integrated-recorder/storage.nfs` with ID `nfs`.
Other providers continue to use the standard Core conformance runner.

The validation and publication workflows build a static, pinned Core runner
and a local Debian image with NFS-Ganesha and its in-memory filesystem.
The wrapper starts a disposable container with no network interfaces except
loopback. The verified provider and Core runner run as UID 65534 with all
capabilities removed and privilege escalation disabled. The container has
read-only input mounts, a read-only root filesystem and bounded temporary
storage, memory, processes and CPU. No host credentials or Docker socket
are mounted. The NFS service and its export exist only inside the container.

For a Linux host with Docker and the pinned Core checkout in `core`, the
same fixture can be prepared with the following commands. Use a trusted
registry checkout and a verified Linux/amd64 provider binary.

```sh
fixture_dir=$(mktemp -d)
CGO_ENABLED=0 go build -C core -trimpath -o "$fixture_dir/storage-provider-conformance-static" ./cmd/storage-provider-conformance
cp scripts/nfs-storage-conformance "$fixture_dir/nfs-storage-conformance"
docker build --tag integrated-recorder-nfs-conformance:local fixtures/nfs-conformance
"$fixture_dir/nfs-storage-conformance" --binary /absolute/path/to/provider --json
rm -rf "$fixture_dir"
```

This protocol fixture exercises the real NFSv3 wire protocol against Ganesha
MEM. Production filesystem durability, capacity and migration testing still
belong in the provider and Core acceptance suites using a Linux kernel NFS
server. The registry continues to verify artifact size, hash, descriptor,
source commit and release metadata.
