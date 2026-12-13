# Blackbox exporter

[Blackbox exporter](https://github.com/prometheus/blackbox_exporter), the Prometheus prober for HTTP, TCP, DNS and ICMP endpoints, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/blackbox-exporter --network app -p 127.0.0.1:9115:9115
curl 'http://127.0.0.1:9115/probe?target=https://jerboa.dev&module=http_2xx'
```

Modules `http_2xx`, `http_post_2xx`, `tcp_connect` and `dns_udp` are in
`/etc/blackbox_exporter/config.yml`; mount your own on
`/etc/blackbox_exporter`. ICMP probes need raw sockets and are not included.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Modules: a volume with your `config.yml` on `/etc/blackbox_exporter` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the port and other flags. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/blackbox-exporter) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `blackbox-exporter:0.29.1-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["blackbox-exporter:0.29.1-1"]

[program]
path = "blackbox-exporter"
args = ["--config.file=/etc/blackbox_exporter/config.yml"]

[run]
memory = "128M"
```

```sh
jerboa build . --name my-blackbox-exporter
```

Built from [`images/blackbox-exporter`](https://github.com/AitorConS/jerboa-images/tree/main/images/blackbox-exporter)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/blackbox-exporter` shows it.
