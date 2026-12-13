# memcached

[memcached](https://memcached.org/), the memory object cache, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/memcached --network app -p 127.0.0.1:11211:11211
printf 'stats\r\nquit\r\n' | nc 127.0.0.1 11211
```

It listens on TCP port 11211 (UDP is off) with 128 MB for items and up to
1024 connections. There is no authentication: publish the port on
`127.0.0.1`, or only on a private network.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:
nothing else: the program reads no environment and no file you can mount.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes the memory limit, connections and port (`-m`, `-c`, `-p` in the arguments); the package is built without SASL, so there are no users. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/memcached) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `memcached:1.6.45`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["memcached:1.6.45"]

[program]
path = "memcached"
# -u: memcached refuses to run as root without naming the user to run as;
# a unikernel has no other.
args = ["-u", "root", "-l", "0.0.0.0", "-p", "11211", "-U", "0", "-m", "128", "-c", "1024"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-memcached
```

Built from [`images/memcached`](https://github.com/AitorConS/jerboa-images/tree/main/images/memcached)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/memcached` shows it.
