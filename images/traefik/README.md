# Traefik

[Traefik](https://traefik.io/traefik/), the reverse proxy and load balancer, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create traefik-routes
jerboa run jerboa/traefik --network app -p 80:80 -p 127.0.0.1:8080:8080 \
  -v traefik-routes:/etc/traefik/dynamic
curl http://127.0.0.1:8080/api/overview
```

- **Entry points:** `web` on port 80 for your routes, and `traefik` on port
  8080 for the API, the dashboard (`/dashboard/`) and `/ping`.
- **Routes:** the file provider reads `/etc/traefik/dynamic`, empty in the
  image: mount a volume with your routes there. Read when Traefik starts.
- **Access:** the API and dashboard on port 8080 have no authentication
  (`--api.insecure`). Publish that port on `127.0.0.1` only.
- There is no Docker or Kubernetes provider: a unikernel has no Docker socket.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Routes, services and middlewares (basic authentication included): files on a volume on `/etc/traefik/dynamic` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0), read when Traefik starts.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes entry points, the dashboard and providers: the static configuration is given as arguments, which Traefik then reads instead of `TRAEFIK_*` variables. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/traefik) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `traefik:3.7.16-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["traefik:3.7.16-1"]
dirs = ["/etc/traefik/dynamic"]

[program]
path = "traefik"
args = [
  "--entrypoints.web.address=:80",
  "--entrypoints.traefik.address=:8080",
  "--api.insecure=true",
  "--api.dashboard=true",
  "--ping=true",
  "--providers.file.directory=/etc/traefik/dynamic",
  "--providers.file.watch=false",
  "--log.level=INFO",
  "--global.checknewversion=false",
  "--global.sendanonymoususage=false",
]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-traefik
```

Built from [`images/traefik`](https://github.com/AitorConS/jerboa-images/tree/main/images/traefik)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/traefik` shows it.
