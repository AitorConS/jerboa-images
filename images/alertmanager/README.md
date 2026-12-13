# Alertmanager

[Alertmanager](https://prometheus.io/docs/alerting/latest/alertmanager/), the alert router of Prometheus, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create alertmanager-data
jerboa run jerboa/alertmanager --network app -p 127.0.0.1:9093:9093 \
  -v alertmanager-data:/var/lib/alertmanager
curl http://127.0.0.1:9093/api/v2/status
```

- **Configuration:** `/etc/alertmanager/alertmanager.yml`, which receives
  alerts and sends them nowhere. Mount your own, with your receivers, on
  `/etc/alertmanager` (`-v alertmanager-conf:/etc/alertmanager:ro`).
- **Data:** silences and notification state in `/var/lib/alertmanager`; mount a
  volume there to keep them. A single instance: clustering is off.
- **Access:** no authentication. Publish the port on `127.0.0.1`, or only on
  a private network.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Routes and receivers: a volume with your `alertmanager.yml` on `/etc/alertmanager` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).
- Silences and notification state: a volume on `/var/lib/alertmanager`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the port and other flags. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/alertmanager) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `alertmanager:0.34.1-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["alertmanager:0.34.1-1"]
dirs = ["/var/lib/alertmanager"]

[program]
path = "alertmanager"
# No cluster: a single instance, without gossip.
args = [
  "--config.file=/etc/alertmanager/alertmanager.yml",
  "--storage.path=/var/lib/alertmanager",
  "--cluster.listen-address=",
  # Silences are written to disk at each maintenance.
  "--data.maintenance-interval=10s",
]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-alertmanager
```

Built from [`images/alertmanager`](https://github.com/AitorConS/jerboa-images/tree/main/images/alertmanager)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/alertmanager` shows it.
