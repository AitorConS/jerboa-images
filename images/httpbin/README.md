# httpbin

[httpbin](https://github.com/mccutchen/go-httpbin) (go-httpbin), the HTTP request and response service, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/httpbin --network app -p 127.0.0.1:8080:8080
curl http://127.0.0.1:8080/get
```

It answers on port 8080 with the endpoints of [httpbin.org](https://httpbin.org/):
echoing requests, chosen status codes, redirects, delays and more. Useful for
testing HTTP clients and proxies.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- go-httpbin's options not given as arguments, through the environment: `-e MAX_BODY_SIZE=...`, `-e MAX_DURATION=...`, `-e ALLOWED_REDIRECT_DOMAINS=...`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the port (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/httpbin) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `go-httpbin:2.26.0`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["go-httpbin:2.26.0"]

[program]
path = "go-httpbin"
args = ["-host", "0.0.0.0", "-port", "8080"]

[run]
memory = "128M"
```

```sh
jerboa build . --name my-httpbin
```

Built from [`images/httpbin`](https://github.com/AitorConS/jerboa-images/tree/main/images/httpbin)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/httpbin` shows it.
