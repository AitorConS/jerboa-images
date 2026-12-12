# Jaeger

[Jaeger](https://www.jaegertracing.io/), the distributed tracing platform (all in one), as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/jaeger --network app -p 127.0.0.1:4318:4318 -p 127.0.0.1:16686:16686
open http://127.0.0.1:16686/
```

- **In:** OTLP over HTTP on port 4318 and over gRPC on port 4317.
- **Out:** the UI and query API on port 16686; health on port 13133
  (`/status`).
- **Storage:** in memory, up to 100,000 traces: they are gone when the VM
  stops. For other storage, mount your own `/etc/jaeger/config.yaml`.
- **Access:** no authentication. Publish the ports on `127.0.0.1`, or only on
  a private network.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- The pipeline: a volume with your `config.yaml` on `/etc/jaeger` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0); it can read the environment with `${env:NAME}`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the arguments. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/jaeger) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `jaeger:2.22.0-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["jaeger:2.22.0-1"]

[program]
path = "jaeger"
args = ["--config", "/etc/jaeger/config.yaml"]

[run]
memory = "512M"
```

```sh
jerboa build . --name my-jaeger
```

Built from [`images/jaeger`](https://github.com/AitorConS/jerboa-images/tree/main/images/jaeger)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/jaeger` shows it.
