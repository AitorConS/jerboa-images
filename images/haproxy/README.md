# HAProxy

[HAProxy](https://www.haproxy.org/), the load balancer and proxy, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/haproxy --network app -p 127.0.0.1:8080:80 -p 127.0.0.1:8404:8404
curl http://127.0.0.1:8080/
```

The configuration is `/etc/haproxy/haproxy.cfg`. The default one answers
`/` on port 80 and serves the statistics page (`/stats`) and Prometheus
metrics (`/metrics`) on port 8404. Mount your own configuration on
`/etc/haproxy` (`-v haproxy-conf:/etc/haproxy:ro`).

HAProxy runs as one process in the foreground (`-db`), using threads; keep
`daemon` and `master-worker` out of your configuration, since a unikernel
cannot fork.

## Environment variables

Rendered into the configuration file before the VM starts (Jerboa's
configuration templates, in releases after 0.1.1): `jerboa run -e NAME=value`
or `--env-file`. A volume with a configuration file of your own (below)
takes the place of the rendered one.

| Variable | Default | What it sets |
| --- | --- | --- |
| `HAPROXY_MAXCONN` | `4096` | global `maxconn`: a number |
| `HAPROXY_TIMEOUT_CONNECT` | `5s` | `timeout connect`: a number with an optional unit `us`, `ms`, `s`, `m`, `h` or `d` |
| `HAPROXY_TIMEOUT_CLIENT` | `30s` | `timeout client`: as above |
| `HAPROXY_TIMEOUT_SERVER` | `30s` | `timeout server`: as above |

A value outside what the table allows is refused before the VM starts,
with an error that names the variable but not the value: the configuration
file takes each value as it is, so a quote or a `;` would break it or add to
it. Refusing them needs a release of Jerboa that knows variable patterns
(0.1.2); an older one renders any value.

HAProxy's own `"${NAME}"` from the environment still works, in a
configuration of yours, for any other name.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- The configuration: a volume with your `haproxy.cfg` on `/etc/haproxy` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0). HAProxy expands `"${NAME}"` in it from the environment (`-e NAME=...`).

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the arguments. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/haproxy) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `haproxy:3.2.26`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["haproxy:3.2.26"]

[program]
path = "haproxy"
args = ["-f", "/etc/haproxy/haproxy.cfg", "-db"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-haproxy
```

Built from [`images/haproxy`](https://github.com/AitorConS/jerboa-images/tree/main/images/haproxy)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/haproxy` shows it.
