# Vector

[Vector](https://vector.dev/), the observability data pipeline, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/vector --network app -p 127.0.0.1:8080:8080
curl -d 'hello' http://127.0.0.1:8080/
jerboa logs <vm>
```

- **Configuration:** `/etc/vector/vector.yaml` takes events over HTTP on port
  8080 and prints them to the console as JSON (`jerboa logs`). Mount your
  own, with your sources and sinks, on `/etc/vector`.
- **API:** port 8686 (`/health`). Data for disk buffers goes to
  `/var/lib/vector`.
- Sources that run programs (`exec`) or read the host (`docker_logs`,
  `journald`, `host_metrics`) do not apply inside a unikernel.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- The pipeline: a volume with your `vector.yaml` on `/etc/vector` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0); it can read the environment with `${NAME}`.
- Buffers and checkpoints: a volume on `/var/lib/vector`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the arguments. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/vector) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `vector:0.60.0`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["vector:0.60.0"]
dirs = ["/var/lib/vector"]

[program]
path = "vector"
args = ["--config", "/etc/vector/vector.yaml"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-vector
```

Built from [`images/vector`](https://github.com/AitorConS/jerboa-images/tree/main/images/vector)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/vector` shows it.
