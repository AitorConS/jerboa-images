# AdGuard Home

[AdGuard Home](https://adguard.com/adguard-home/overview.html), the network-wide ad and tracker blocking DNS server, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create adguard-work
jerboa volume create adguard-conf
jerboa run jerboa/adguard-home --network app -p 127.0.0.1:3000:3000 -p 53:53/udp \
  -v adguard-work:/opt/adguardhome/work -v adguard-conf:/opt/adguardhome/conf
open http://127.0.0.1:3000/
```

- **First start:** open port 3000 to run the setup wizard; keep the web
  interface on port 3000 and DNS on port 53.
- **Data:** the configuration in `/opt/adguardhome/conf` and the query log,
  statistics and filters in `/opt/adguardhome/work`. Mount volumes on both
  to keep them across VMs.
- DNS over UDP on port 53; DHCP is not available in a unikernel. Automatic
  updates are off: pull a newer image instead.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Settings, users and the DNS port are made in the setup wizard and kept in `/opt/adguardhome/conf`: keep that on a volume (`-v adguard-conf:/opt/adguardhome/conf`).

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the web port (`--web-addr` in the arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/adguard-home) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `adguardhome:0.107.79-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["adguardhome:0.107.79-1"]
dirs = ["/opt/adguardhome/work", "/opt/adguardhome/conf"]

[program]
path = "adguardhome"
args = ["--work-dir", "/opt/adguardhome/work", "--config", "/opt/adguardhome/conf/AdGuardHome.yaml", "--no-check-update", "--web-addr", "0.0.0.0:3000"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-adguard-home
```

Built from [`images/adguard-home`](https://github.com/AitorConS/jerboa-images/tree/main/images/adguard-home)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/adguard-home` shows it.
