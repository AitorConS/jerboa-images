# Redis

[Redis](https://redis.io/), the in-memory data store, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa run jerboa/redis --network app -p 127.0.0.1:6379:6379
redis-cli -h 127.0.0.1 ping
```

- **Persistence:** none. Data is kept in memory (`save ""`,
  `appendonly no` in `/etc/redis/redis.conf`), so it is gone when the VM
  stops: use it as a cache.
- **Access:** it listens on every interface (`protected-mode no`), without a
  password unless you set `REDIS_PASSWORD` (below). Publish the port on
  `127.0.0.1`, or only on a private network.

## Environment variables

Rendered into the configuration file before the VM starts (Jerboa's
configuration templates, in releases after 0.1.1): `jerboa run -e NAME=value`
or `--env-file`. A volume with a configuration file of your own (below)
takes the place of the rendered one.

| Variable | Secret | Default | What it sets |
| --- | --- | --- | --- |
| `REDIS_PASSWORD` | yes | (none) | `requirepass`: the default user's password. Spaces and any character but `"`, `\` and a line break. |
| `REDIS_MAXMEMORY` | no | `0` (no limit) | `maxmemory`: a number with an optional unit `k`, `kb`, `m`, `mb`, `g` or `gb`, e.g. `256mb` |
| `REDIS_MAXMEMORY_POLICY` | no | `noeviction` | `maxmemory-policy`: `noeviction`, `allkeys-lru`, `allkeys-lfu`, `allkeys-random`, `volatile-lru`, `volatile-lfu`, `volatile-random` or `volatile-ttl` |

A value outside what the table allows is refused before the VM starts,
with an error that names the variable but not the value: the configuration
file takes each value as it is, so a quote or a `;` would break it or add to
it. Refusing them needs a release of Jerboa that knows variable patterns
(0.1.2); an older one renders any value.

A secret value is kept out of `jerboa inspect`, the VM's environment and the
daemon's logs: the server reads it from the rendered file only.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:
the variables above, or a volume with your `redis.conf` on `/etc/redis`.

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
