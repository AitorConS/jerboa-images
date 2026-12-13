# Mailpit

[Mailpit](https://mailpit.axllent.org/), the email and SMTP testing tool, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/mailpit --network app -p 127.0.0.1:1025:1025 -p 127.0.0.1:8025:8025
open http://127.0.0.1:8025/
```

Point your application's SMTP at port 1025 and read what it sends in the web
UI or API on port 8025. Messages are stored in `/data/mailpit.db`: mount a
volume on `/data` to keep them. There is no authentication: publish the
ports on `127.0.0.1` only.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Mailpit's `MP_*` variables not given as arguments: `-e MP_UI_AUTH=user:password`, `-e MP_SMTP_AUTH=...`, `-e MP_MAX_MESSAGES=...`.
- Messages: a volume on `/data`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the ports and the database path (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/mailpit) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `mailpit:1.32.0-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["mailpit:1.32.0-1"]
dirs = ["/data"]

[program]
path = "mailpit"
args = ["--database", "/data/mailpit.db", "--smtp", "0.0.0.0:1025", "--listen", "0.0.0.0:8025", "--disable-version-check"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-mailpit
```

Built from [`images/mailpit`](https://github.com/AitorConS/jerboa-images/tree/main/images/mailpit)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/mailpit` shows it.
