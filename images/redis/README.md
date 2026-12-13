# Redis

[Redis](https://redis.io/), the in-memory data store, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/redis --network app -p 127.0.0.1:6379:6379
redis-cli -h 127.0.0.1 ping
```

- **Persistence:** none. Data is kept in memory (`--save ""`,
  `--appendonly no`), so it is gone when the VM stops: use it as a cache.
- **Access:** it listens on every interface without a password
  (`--protected-mode no`). Publish the port on `127.0.0.1`, or only on a
  private network.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:
nothing else: the program reads no environment and no file you can mount.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes a password (`--requirepass` in the arguments), memory limits and any other setting. There is no persistence: saving forks a child. Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/redis) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `redis:7.2.16`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["redis:7.2.16"]

[program]
path = "redis-server"
args = ["--bind", "0.0.0.0", "--protected-mode", "no", "--save", "", "--appendonly", "no"]

[run]
memory = "256M"
```

```sh
jerboa build . --name my-redis
```

Built from [`images/redis`](https://github.com/AitorConS/jerboa-images/tree/main/images/redis)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/redis` shows it.
