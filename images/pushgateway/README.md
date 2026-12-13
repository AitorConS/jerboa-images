# Pushgateway

[Pushgateway](https://github.com/prometheus/pushgateway), the Prometheus push acceptor for batch jobs, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/pushgateway --network app -p 127.0.0.1:9091:9091
echo 'backup_duration_seconds 42' | curl --data-binary @- http://127.0.0.1:9091/metrics/job/backup
```

Pushed metrics are saved to `/data/metrics` every 5 seconds: mount a volume
on `/data` to keep them across VMs. There is no authentication: publish the
port on `127.0.0.1`, or only on a private network.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Pushed metrics: a volume on `/data`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the port and other flags. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/pushgateway) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `pushgateway:1.11.4-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["pushgateway:1.11.4-1"]
dirs = ["/data"]

[program]
path = "pushgateway"
args = ["--persistence.file=/data/metrics", "--persistence.interval=5s"]

[run]
memory = "128M"
```

```sh
jerboa build . --name my-pushgateway
```

Built from [`images/pushgateway`](https://github.com/AitorConS/jerboa-images/tree/main/images/pushgateway)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/pushgateway` shows it.
