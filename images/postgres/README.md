# PostgreSQL

[PostgreSQL](https://www.postgresql.org/), the relational database, as a [Jerboa](https://github.com/JerboaVM/jerboa)
unikernel for linux/amd64 and linux/arm64: stock PostgreSQL built from the
upstream source, with the defaults of the official Docker image.

```sh
jerboa network create app
jerboa volume create pgdata --size 2G \
  --seed-pkg postgresql:19.0 --pkg-source jerboa --src /var/lib/postgresql/data
jerboa run jerboa/postgres --network app -p 127.0.0.1:5432:5432 \
  -v pgdata:/var/lib/postgresql/data
psql -h 127.0.0.1 -U postgres     # password: postgres
```

- **Superuser:** `postgres`, password **`postgres`**: change it at once
  (`ALTER USER postgres PASSWORD '...'`). Every host authenticates with
  `scram-sha-256`; there is no Unix socket.
- **Data:** `/var/lib/postgresql/data/pgdata`, made by `initdb` when the
  package was built (`initdb` runs `postgres` as another program, which a
  unikernel cannot). Mount a volume on `/var/lib/postgresql/data` seeded from
  the package of the same version (above): an empty volume would hide the
  data directory, and without a volume the data and your password changes are
  gone with the VM.
- **Processes:** PostgreSQL forks a backend per connection, with the kernel's
  fork capability (`[program] fork = 128`: the postmaster, its workers and
  100 connections). There is no `exec`.
- **Root:** the server runs as the guest's only user, root; the package skips
  PostgreSQL's refusal to run as root and its check that the data directory is
  private (Jerboa keeps directories at 0755). Nothing else is changed.
- Versions 19, 18 and 17. A data directory only opens with the major version
  that made it: seed a new volume for another one.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Passwords, users, databases and settings, in SQL: `ALTER USER`,
  `CREATE USER`, `CREATE DATABASE`, `ALTER SYSTEM SET ...` (kept in
  `postgresql.auto.conf`). On the volume, they stay.
- `pg_hba.conf` and `postgresql.conf` are in the data directory, on the volume.

`POSTGRES_PASSWORD`, `POSTGRES_USER` and `POSTGRES_DB` do not apply: the
official image's entry-point script reads them, and a unikernel runs the
server only.

Building an image of your own changes the server's arguments (port,
`max_connections`, `shared_buffers`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["postgresql:19.0"]
disk_size = "1G"

[program]
path = "/usr/local/bin/postgres"
args = ["-D", "/var/lib/postgresql/data/pgdata", "-c", "max_connections=200", "-c", "shared_buffers=256MB"]
fork = 256

[run]
memory = "2G"
```

```sh
jerboa build . --name my-postgres
```

Built from [`images/postgres`](https://github.com/AitorConS/jerboa-images/tree/main/images/postgres)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/postgres` shows it.
