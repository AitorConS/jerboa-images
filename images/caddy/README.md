# Caddy

[Caddy](https://caddyserver.com/) 2.11, the web server, serving static files, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/caddy --network app -p 127.0.0.1:8080:80
curl http://127.0.0.1:8080/
```

It serves `/srv` over plain HTTP on port 80 with the Caddyfile in
`/etc/caddy/Caddyfile`. The admin API, automatic HTTPS and the saved
configuration are off, and Caddy keeps its data under `/tmp`. To serve your
own site, mount a volume holding it on `/srv` (`-v site:/srv:ro`).

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Your site: a volume on `/srv` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0) (`:ro` is fine).
- The configuration: a volume with your `Caddyfile` on `/etc/caddy` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0). Caddy's data and saved configuration stay under `/tmp` (`XDG_DATA_HOME`, `XDG_CONFIG_HOME`).

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do: a Caddyfile of yours can use them as `{$NAME}`.

Building an image of your own from the same package changes the arguments, the environment and the files baked in. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/caddy) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `caddy:2.11.7`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["caddy:2.11.7"]
dirs = ["/tmp"]

[program]
path = "caddy"
args = ["run", "--config", "/etc/caddy/Caddyfile", "--adapter", "caddyfile"]

[env]
HOME = "/tmp"
XDG_CONFIG_HOME = "/tmp/config"
XDG_DATA_HOME = "/tmp/data"

[run]
memory = "256M"
```

```sh
jerboa build . --name my-caddy
```

Built from [`images/caddy`](https://github.com/AitorConS/jerboa-images/tree/main/images/caddy)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/caddy` shows it.
