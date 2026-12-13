# CoreDNS

[CoreDNS](https://coredns.io/), the DNS server, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/coredns --network app -p 127.0.0.1:1053:53/udp
dig @127.0.0.1 -p 1053 example.jerboa.test
```

- **Configuration:** `/etc/coredns/Corefile` answers names from its `hosts`
  block (`example.jerboa.test` as an example) and the `whoami` plugin for
  anything else. Mount your own Corefile on `/etc/coredns`, for example with
  `forward . 9.9.9.9` to resolve other names.
- **Ports:** DNS over UDP on port 53, health on port 8080 (`/health`),
  readiness on port 8181 (`/ready`) and Prometheus metrics on port 9153.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Zones and plugins: a volume with your `Corefile` on `/etc/coredns` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0). A Corefile can read the environment with `{$NAME}`, set with `-e NAME=...`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the arguments. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/coredns) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `coredns:1.15.0-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["coredns:1.15.0-1"]

[program]
path = "coredns"
args = ["-conf", "/etc/coredns/Corefile"]

[run]
memory = "128M"
```

```sh
jerboa build . --name my-coredns
```

Built from [`images/coredns`](https://github.com/AitorConS/jerboa-images/tree/main/images/coredns)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/coredns` shows it.
