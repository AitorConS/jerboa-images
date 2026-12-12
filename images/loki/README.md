# Loki

[Loki](https://grafana.com/oss/loki/), the log aggregation system, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create loki-data --size 10G
jerboa run jerboa/loki --network app -p 127.0.0.1:3100:3100 -v loki-data:/var/lib/loki
curl http://127.0.0.1:3100/ready
```

- **Configuration:** `/etc/loki/config.yaml`: a single instance with its
  index and chunks on the filesystem under `/var/lib/loki`, and the write-ahead log
  in `/var/lib/loki/wal`. Mount a volume on `/var/lib/loki` to keep logs across VMs.
- **Pushing logs:** the Loki push API on port 3100, from Promtail, Grafana
  Alloy, Vector, the OpenTelemetry Collector or any HTTP client.
- **Access:** no authentication (`auth_enabled: false`). Publish the port on
  `127.0.0.1`, or only on a private network.
- Usage reporting to Grafana is off.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- The configuration: a volume with your `config.yaml` on `/etc/loki` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).
- Data: a volume on `/var/lib/loki`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the arguments (`-config.expand-env` is not set, so the configuration does not read the environment). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/loki) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `loki:3.7.9-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["loki:3.7.9-1"]
dirs = ["/var/lib/loki"]
disk_size = "512M"

[program]
path = "loki"
args = ["-config.file=/etc/loki/config.yaml"]

[run]
memory = "512M"
```

```sh
jerboa build . --name my-loki
```

Built from [`images/loki`](https://github.com/AitorConS/jerboa-images/tree/main/images/loki)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/loki` shows it.
