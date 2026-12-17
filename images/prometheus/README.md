# Prometheus

[Prometheus](https://prometheus.io/), the monitoring system and time series database, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create prometheus-data
jerboa run jerboa/prometheus --network app -p 127.0.0.1:9090:9090 \
  -v prometheus-data:/var/lib/prometheus
curl 'http://127.0.0.1:9090/api/v1/query?query=up'
```

- **Configuration:** `/etc/prometheus/prometheus.yml`, which scrapes
  Prometheus itself. Mount your own on `/etc/prometheus`
  (`-v prometheus-conf:/etc/prometheus:ro`); `POST /-/reload` reloads it.
- **Data:** `/var/lib/prometheus`. Mount a volume there to keep it across VMs.
- **Access:** the API and the web UI have no authentication. Publish the port
  on `127.0.0.1`, or only on a private network.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Environment variables

Rendered into the configuration file before the VM starts (Jerboa's
configuration templates, in releases after 0.1.1): `jerboa run -e NAME=value`
or `--env-file`. A volume with a configuration file of your own (below)
takes the place of the rendered one.

| Variable | Default | What it sets |
| --- | --- | --- |
| `PROMETHEUS_SCRAPE_INTERVAL` | `15s` | global `scrape_interval`: a duration such as `30s`, `1m` or `1h30m` |
| `PROMETHEUS_EVALUATION_INTERVAL` | `15s` | global `evaluation_interval`: as above |

A value outside what the table allows is refused before the VM starts,
with an error that names the variable but not the value: the configuration
file takes each value as it is, so a quote or a `;` would break it or add to
it. Refusing them needs a release of Jerboa that knows variable patterns
(0.1.2); an older one renders any value.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Scrape targets and rules: a volume with your `prometheus.yml` on `/etc/prometheus` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0); `POST /-/reload` reads it again.
- The database: a volume on `/var/lib/prometheus`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes retention, the port and web authentication (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/prometheus) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `prometheus:3.15.1-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["prometheus:3.15.1-1"]
dirs = ["/var/lib/prometheus"]
disk_size = "512M"

[program]
path = "prometheus"
args = [
  "--config.file=/etc/prometheus/prometheus.yml",
  "--storage.tsdb.path=/var/lib/prometheus",
  "--web.listen-address=:9090",
  "--web.enable-lifecycle",
]

[run]
memory = "512M"
```

```sh
jerboa build . --name my-prometheus
```

Built from [`images/prometheus`](https://github.com/AitorConS/jerboa-images/tree/main/images/prometheus)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/prometheus` shows it.
