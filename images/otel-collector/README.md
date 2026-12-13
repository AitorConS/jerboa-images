# OpenTelemetry Collector

[OpenTelemetry Collector](https://opentelemetry.io/docs/collector/), the vendor-neutral telemetry pipeline (core distribution), as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/otel-collector --network app -p 127.0.0.1:4318:4318
```

- **Configuration:** `/etc/otelcol/config.yaml` receives traces, metrics and
  logs over OTLP (HTTP on port 4318, gRPC on port 4317) and prints them to
  the console (`jerboa logs`). Mount your own, with your exporters, on
  `/etc/otelcol`.
- **Health:** port 13133.
- This is the core distribution: its components are listed on
  [GitHub](https://github.com/open-telemetry/opentelemetry-collector-releases/tree/main/distributions/otelcol).

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- The pipeline: a volume with your `config.yaml` on `/etc/otelcol` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0); it can read the environment with `${env:NAME}`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the arguments. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/otel-collector) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `otelcol:0.163.2-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["otelcol:0.163.2-1"]

[program]
path = "otelcol"
args = ["--config=/etc/otelcol/config.yaml"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-otel-collector
```

Built from [`images/otel-collector`](https://github.com/AitorConS/jerboa-images/tree/main/images/otel-collector)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/otel-collector` shows it.
