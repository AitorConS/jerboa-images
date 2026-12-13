# etcd

[etcd](https://etcd.io/), the distributed, reliable key-value store, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create etcd-data
jerboa run jerboa/etcd --network app -p 127.0.0.1:2379:2379 -v etcd-data:/etcd-data
etcdctl --endpoints=http://127.0.0.1:2379 put greeting hello
```

- **One member:** a single-node cluster named `jerboa`, with clients on port
  2379 (gRPC and the JSON gateway) and peers on `127.0.0.1:2380` only.
- **Data:** `/etcd-data`. Mount a volume there to keep it across VMs.
- **Address:** it advertises `http://127.0.0.1:2379` to clients; pass
  `--advertise-client-urls` with the address clients use if they look it up.
- **Access:** no authentication or TLS. Publish the port on `127.0.0.1`, or
  only on a private network.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Settings not given as arguments, through the environment: `-e ETCD_QUOTA_BACKEND_BYTES=...`, `-e ETCD_AUTO_COMPACTION_RETENTION=...` (an argument wins over its variable).
- Users and authentication: `etcdctl user add root` and `etcdctl auth enable`, kept with the data in `/etcd-data` on a volume.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the listen and advertise addresses (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/etcd) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `etcd:3.7.3-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["etcd:3.7.3-1"]
dirs = ["/etcd-data"]
# The write-ahead log preallocates 64 MB.
disk_size = "512M"

[program]
path = "etcd"
args = [
  "--name=jerboa",
  "--data-dir=/etcd-data",
  "--listen-client-urls=http://0.0.0.0:2379",
  "--advertise-client-urls=http://127.0.0.1:2379",
  "--listen-peer-urls=http://127.0.0.1:2380",
  "--initial-advertise-peer-urls=http://127.0.0.1:2380",
  "--initial-cluster=jerboa=http://127.0.0.1:2380",
]

[run]
memory = "512M"
```

```sh
jerboa build . --name my-etcd
```

Built from [`images/etcd`](https://github.com/AitorConS/jerboa-images/tree/main/images/etcd)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/etcd` shows it.
