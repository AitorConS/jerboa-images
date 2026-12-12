# static-web-server

[static-web-server](https://static-web-server.net/), the small, fast static file server, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/static-web-server --network app -p 127.0.0.1:8080:80
curl http://127.0.0.1:8080/
```

It serves `/srv` on port 80, with a health endpoint at `/health`. To serve
your own site, mount a volume holding it on `/srv` (`-v site:/srv:ro`).

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Your site: a volume on `/srv` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).
- Options not given as arguments, through `SERVER_*`: `-e SERVER_CORS_ALLOW_ORIGINS=...`, `-e SERVER_CACHE_CONTROL_HEADERS=false`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the port and basic authentication (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/static-web-server) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `static-web-server:2.44.1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["static-web-server:2.44.1"]

[program]
path = "static-web-server"
args = ["--port", "80", "--root", "/srv", "--health", "--log-level", "info"]

[run]
memory = "128M"
```

```sh
jerboa build . --name my-static-web-server
```

Built from [`images/static-web-server`](https://github.com/AitorConS/jerboa-images/tree/main/images/static-web-server)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/static-web-server` shows it.
