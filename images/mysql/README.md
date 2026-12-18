# MySQL

[MySQL](https://www.mysql.com/) 8.4 LTS, the relational database, as a [Jerboa](https://github.com/JerboaVM/jerboa)
unikernel for linux/amd64 and linux/arm64: Oracle's own generic Linux build,
with the defaults of the official Docker image.

```sh
jerboa network create app
jerboa volume create mysqldata --size 2G \
  --seed-pkg mysql:8.4.11 --pkg-source jerboa --src /var/lib/mysql
jerboa run jerboa/mysql --network app -p 127.0.0.1:3306:3306 \
  -v mysqldata:/var/lib/mysql --env-file mysql.env
mysql -h 127.0.0.1 -u root -p     # password: MYSQL_ROOT_PASSWORD
```

where `mysql.env` holds `MYSQL_ROOT_PASSWORD=...` (and, if you want them,
`MYSQL_DATABASE`, `MYSQL_USER`, `MYSQL_PASSWORD`). Without it the account is
`root`/`root`.

## Environment variables

As in the official image, they apply **once**: on the first run with them on
a data volume. Jerboa's daemon boots the server once on its own, reachable
only from the host, runs the statements from `--init-file`, and records on the
volume that it was done; later runs on that volume leave it alone and say so.
They need a release of Jerboa after 0.1.1.

| Variable | Secret | Default | What it does |
| --- | --- | --- | --- |
| `MYSQL_ROOT_PASSWORD` | yes | (`root`) | Password of `root@'%'` and `root@localhost`. Required to initialize. |
| `MYSQL_DATABASE` | no | | Database to create. |
| `MYSQL_USER` | no | | User to create, with every privilege on `MYSQL_DATABASE`. Not `root`. |
| `MYSQL_PASSWORD` | yes | | Password of `MYSQL_USER`; required with it. |

The passwords are not in `jerboa inspect`, the VM's environment, the daemon's
logs or any command line; the statements are on a volume of the initializing
VM's own, removed once it stops. A run with these variables and no volume on
`/var/lib/mysql` is refused: the initialization would be lost with the VM.
A volume Jerboa has not initialized is initialized even if its passwords
were changed by hand: the daemon cannot tell without logging in.
`MYSQL_ALLOW_EMPTY_PASSWORD`, `MYSQL_RANDOM_ROOT_PASSWORD` and
`/docker-entrypoint-initdb.d` are not supported.

- **Account:** `root@'%'`, password **`root`**: change it at once (below).
- **Data:** `/var/lib/mysql`, initialized when the package was built
  (`mysqld --initialize` is a server run of its own). Mount a volume there
  seeded from the package (above): an empty volume would hide the data
  directory. The server makes its own UUID and TLS certificate at first
  start, as each Docker container does.
- **Configuration:** `/etc/my.cnf`, as the official image's, then every file
  in `/etc/mysql/conf.d/`. InnoDB's Linux native AIO is off: the kernel does
  not have it, and InnoDB's own I/O threads do the work.
- Ports 3306, and 33060 for the X protocol.
- **Known kernel gap:** at each start the console shows `unimplemented system
  call 236` on arm64 (239 on amd64). That is `get_mempolicy`, with which
  libnuma looks for NUMA support; the Jerboa kernel does not have it yet, and
  mysqld runs without NUMA as it would on a machine without it. The image's
  test tolerates that line only (`console-allow.arm64`, `console-allow.amd64`).

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Passwords, users and databases, in SQL; on the volume, they stay:

  ```sql
  ALTER USER 'root'@'%' IDENTIFIED BY 'a-long-secret';
  ALTER USER 'root'@'localhost' IDENTIFIED BY 'a-long-secret';
  CREATE DATABASE app;
  CREATE USER 'app'@'%' IDENTIFIED BY 'another-secret';
  GRANT ALL ON app.* TO 'app'@'%';
  ```
- Server settings: `.cnf` files on a volume on `/etc/mysql/conf.d` (made from
  a directory of yours with `jerboa volume create NAME --from-dir DIR`, or
  `jerboa run -v ./conf.d:/etc/mysql/conf.d:copy,ro`). The image's own
  `--init-file` (for the variables above) takes the place of an `init_file`
  there: SQL to run at each start needs an image of your own (below).

Building an image of your own puts settings in it for every VM: files under
`etc/mysql/conf.d/` next to this `unikernel.toml`, or arguments:

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["mysql:8.4.11"]
disk_size = "1G"

[program]
path = "/usr/local/bin/mysqld"
args = ["--max-connections=500", "--innodb-buffer-pool-size=512M"]

[run]
memory = "2G"
```

```sh
jerboa build . --name my-mysql
```

Built from [`images/mysql`](https://github.com/AitorConS/jerboa-images/tree/main/images/mysql)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/mysql` shows it.
