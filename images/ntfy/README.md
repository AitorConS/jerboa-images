# ntfy

[ntfy](https://ntfy.sh/), the HTTP-based publish-subscribe notification service, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/ntfy --network app -p 127.0.0.1:8080:80
curl -d 'Backup done' http://127.0.0.1:8080/mytopic
```

Messages are cached for 12 hours in `/var/cache/ntfy/cache.db`: mount a
volume on `/var/cache/ntfy` to keep them across VMs. Anyone who can reach the
port can publish and subscribe: publish it on `127.0.0.1`, or configure
access control with `--auth-file` and `--auth-default-access`.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- ntfy's `NTFY_*` variables not given as arguments: `-e NTFY_BASE_URL=...`, `-e NTFY_AUTH_FILE=/var/cache/ntfy/user.db -e NTFY_AUTH_DEFAULT_ACCESS=deny-all` for users.
- The cache (and a user database): a volume on `/var/cache/ntfy`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the port and cache settings (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/ntfy) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `ntfy:2.34.0-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["ntfy:2.34.0-1"]
dirs = ["/var/cache/ntfy"]

[program]
path = "ntfy"
args = ["serve", "--listen-http", ":80", "--cache-file", "/var/cache/ntfy/cache.db", "--cache-duration", "12h"]

[run]
memory = "128M"
```

```sh
jerboa build . --name my-ntfy
```

Built from [`images/ntfy`](https://github.com/AitorConS/jerboa-images/tree/main/images/ntfy)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/ntfy` shows it.
