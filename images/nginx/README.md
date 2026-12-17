# nginx

[nginx](https://nginx.org/), the web server, serving static files, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/nginx --network app -p 127.0.0.1:8080:80
curl http://127.0.0.1:8080/
```

It serves `/etc/nginx/html` on port 80 with the configuration in
`/etc/nginx/conf/nginx.conf`: one process in the foreground, temporary files
in `/tmp`, errors on the console. To serve your own site, mount a volume
holding it on `/etc/nginx/html` (`-v site:/etc/nginx/html:ro`).

1.30 is nginx's stable line and 1.31 its mainline. The package is built
without the rewrite and gzip modules.

## Environment variables

Rendered into the configuration file before the VM starts (Jerboa's
configuration templates, in releases after 0.1.1): `jerboa run -e NAME=value`
or `--env-file`. A volume with a configuration file of your own (below)
takes the place of the rendered one.

| Variable | Default | What it sets |
| --- | --- | --- |
| `NGINX_PORT` | `80` | `listen`: the port in the guest, digits only (publish it with `-p HOST:PORT`) |
| `NGINX_SERVER_NAME` | `_` | `server_name`: names and wildcards (`*.example.com`) separated by spaces; no regular expressions |
| `NGINX_CLIENT_MAX_BODY_SIZE` | `1m` | `client_max_body_size`: a number with an optional unit `k`, `m` or `g` |
| `NGINX_WORKER_CONNECTIONS` | `1024` | `worker_connections`: a number |

A value outside what the table allows is refused before the VM starts,
with an error that names the variable but not the value: the configuration
file takes each value as it is, so a quote or a `;` would break it or add to
it. Refusing them needs a release of Jerboa that knows variable patterns
(0.1.2); an older one renders any value.

## Reload: not supported, restart instead

nginx runs as one process (`master_process off`): a unikernel has no master
process to start new workers. nginx cannot reload its configuration that way,
so **do not send it SIGHUP** (`jerboa exec NAME --signal SIGHUP`): it keeps
running but stops serving, and logs `worker_connections are not enough` for
every request. To apply a new configuration, start a new VM: `jerboa stop
NAME`, `jerboa rm NAME`, then `jerboa run` with the new `-e` values. SIGTERM
(`jerboa stop`) still stops it in order.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Your site: a volume on `/etc/nginx/html` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0) (`:ro` is fine).
- The configuration: a volume with your `nginx.conf` and `mime.types` on `/etc/nginx/conf` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes modules: the package is built without rewrite and gzip. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/nginx) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `nginx:1.30.6`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["nginx:1.30.6"]
dirs = ["/tmp"]

[program]
path = "nginx"
args = ["-p", "/etc/nginx", "-c", "/etc/nginx/conf/nginx.conf"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-nginx
```

Built from [`images/nginx`](https://github.com/AitorConS/jerboa-images/tree/main/images/nginx)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/nginx` shows it.
