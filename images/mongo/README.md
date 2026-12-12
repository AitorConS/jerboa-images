# MongoDB

[MongoDB](https://www.mongodb.com/) Community Server, the document database, as a [Jerboa](https://github.com/JerboaVM/jerboa)
unikernel for linux/amd64 and linux/arm64: MongoDB's own build of `mongod`
for Ubuntu 24.04, with the defaults of the official Docker image.

```sh
jerboa network create app
jerboa volume create mongodata --size 2G
jerboa run jerboa/mongo --network app -p 127.0.0.1:27017:27017 -v mongodata:/data/db
mongosh mongodb://127.0.0.1:27017
```

- **No authentication,** as the official image without
  `MONGO_INITDB_ROOT_USERNAME`: publish the port on `127.0.0.1` or a private
  network, or turn it on (below).
- **Data:** `/data/db`. `mongod` initializes an empty directory itself, so an
  empty volume is all it needs.
- **Hardware:** MongoDB's builds need AVX on x86-64 and ARMv8.2-A on ARM64;
  they do not start on a Raspberry Pi 4 or older.
- **CPUs:** up to 64 vCPUs. The package carries
  `/sys/devices/system/cpu/possible` (0-63), which `mongod`'s allocator reads
  and the Jerboa kernel, having no sysfs, does not provide.
- **License:** the Server Side Public License (SSPL), which has obligations of
  its own for offering MongoDB to others as a service.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Users, on the volume: `db.getSiblingDB("admin").createUser({user: "root", pwd: "...", roles: ["root"]})`.

`MONGO_INITDB_ROOT_USERNAME` and `MONGO_INITDB_ROOT_PASSWORD` do not apply:
the official image's entry-point script reads them, and a unikernel runs
`mongod` only.

Building an image of your own turns authentication on, or changes any other
option:

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["mongodb:8.0.40"]
disk_size = "1G"
dirs = ["/data/db", "/data/configdb", "/tmp"]

[program]
path = "/usr/local/bin/mongod"
args = ["--bind_ip_all", "--dbpath=/data/db", "--nounixsocket", "--auth"]

[run]
memory = "1G"
```

```sh
jerboa build . --name my-mongo
```

Built from [`images/mongo`](https://github.com/AitorConS/jerboa-images/tree/main/images/mongo)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/mongo` shows it.
