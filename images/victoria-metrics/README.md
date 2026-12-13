# VictoriaMetrics

[VictoriaMetrics](https://victoriametrics.com/), the time series database (single node), as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create vm-data --size 10G
jerboa run jerboa/victoria-metrics --network app -p 127.0.0.1:8428:8428 -v vm-data:/data
curl -d 'temperature{room="lab"} 21.5' http://127.0.0.1:8428/api/v1/import/prometheus
```

- **Data:** `/data`, kept for a month (`-retentionPeriod=1`). Mount a volume
  there to keep it across VMs.
- **Ingestion and queries:** Prometheus remote write, the Prometheus
  exposition format, InfluxDB line protocol, and PromQL/MetricsQL on port
  8428.
- **Access:** no authentication. Publish the port on `127.0.0.1`, or only on
  a private network.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Data: a volume on `/data`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes retention, the port and other flags (`-envflag.enable` is not set, so no variables). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/victoria-metrics) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `victoria-metrics:1.154.1-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["victoria-metrics:1.154.1-1"]
dirs = ["/data"]
disk_size = "512M"

[program]
path = "victoria-metrics"
args = ["-storageDataPath=/data", "-retentionPeriod=1", "-httpListenAddr=:8428", "-storage.minFreeDiskSpaceBytes=32MB"]

[run]
memory = "512M"
```

```sh
jerboa build . --name my-victoria-metrics
```

Built from [`images/victoria-metrics`](https://github.com/AitorConS/jerboa-images/tree/main/images/victoria-metrics)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/victoria-metrics` shows it.
