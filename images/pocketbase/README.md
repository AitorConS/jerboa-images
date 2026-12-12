# PocketBase

[PocketBase](https://pocketbase.io/), the backend in one file: database, auth, files and admin UI, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create pb-data
jerboa run jerboa/pocketbase --network app -p 127.0.0.1:8090:8090 -v pb-data:/pb_data
jerboa logs <vm>    # the link to create the first superuser
```

- **First start:** the console (`jerboa logs`) shows a link to create the
  first superuser; open it, with the host and port you published.
- **Data:** the database and uploaded files in `/pb_data`. Mount a volume
  there to keep them across VMs. Static files are served from `/pb_public`,
  JavaScript migrations and hooks are read from `/pb_migrations` and
  `/pb_hooks`: mount volumes there to use them.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Hooks, migrations and public files: volumes on `/pb_hooks`, `/pb_migrations` and `/pb_public` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).
- The first superuser: the link on the console (`jerboa logs`); the database is in `/pb_data`, on a volume.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the port (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/pocketbase) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `pocketbase:0.40.6-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["pocketbase:0.40.6-1"]
dirs = ["/pb_data", "/pb_public", "/pb_migrations", "/pb_hooks"]
disk_size = "512M"

[program]
path = "pocketbase"
args = ["serve", "--http=0.0.0.0:8090", "--dir=/pb_data", "--publicDir=/pb_public", "--migrationsDir=/pb_migrations", "--hooksDir=/pb_hooks"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-pocketbase
```

Built from [`images/pocketbase`](https://github.com/AitorConS/jerboa-images/tree/main/images/pocketbase)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/pocketbase` shows it.
