# Official NFS provider conformance

Only the official storage provider with ID `nfs` from
`https://github.com/integrated-recorder/storage.nfs` uses this fixture.
A server and an existing export are required for the pinned Core black-box
runner. Other providers keep the standard runner. Both publication and
validation still verify source commits, artifact sizes and hashes, release
metadata, all mandatory operations and the returned descriptor.

NFS 0.2.0 defaults to NFSv3 with AUTH_SYS for existing two-field
configurations. This registry check runs that path for both versions.
The [provider release workflow](https://github.com/integrated-recorder/storage.nfs/blob/v0.2.0/.github/workflows/ci.yml)
additionally checks NFSv4.0–4.2 against a Linux kernel server with a private
MIT KDC, including a krb5p-only export, failed authentication, the browser
configuration flow and byte-for-byte reads across provider versions. The
registry does not receive Kerberos credentials. See the [provider guide](https://github.com/integrated-recorder/storage.nfs/blob/v0.2.0/README.md)
for required NAS settings and Core compatibility.

The disposable GitHub-hosted Ubuntu 24.04 workflow prepares kernel NFSv3
and rpcbind without starting host services. `scripts/with-nfs-server` refuses
existing services and exports. It starts a loopback-only Docker network
namespace and a temporary Linux kernel export in that namespace. The
`insecure` port option is limited to this loopback test export. Root
squashing remains enabled. A separate, unprivileged container runs the
staged verified provider and unchanged static Core runner as 10001:10001,
with no capabilities, a read-only root and input directory, bounded
temporary storage and resource limits. It receives no host filesystem
export bind, credentials or Docker socket. The wrapper tears down the
services, export and temporary files on exit.

Use the validation workflow for this test. It cannot run on an existing
server. For separate testing on an isolated export, use the pinned Core
`storage-provider-conformance` with `--binary`, `--config` and `--json`.
The private config file should contain
`{"values":{"server":"192.168.50.12","export":"/test-only"}}`.
Use only a disposable empty export. The test creates and deletes objects.

The in-memory NFS-Ganesha MEM fixture failed the mandatory atomic
replacement check with this provider. Compatibility with that backend
is not established. The registry uses a real kernel server and does not
skip or relax that check. Independent mount, durability and migration
tests live in the provider and Core acceptance suites.
