# MongoDB

Official MongoDB Community Server image for Jerboa unikernels (`linux/amd64` and `linux/arm64`).

## License notice (SSPL-1.0)

MongoDB Community Server is licensed under the **Server Side Public License (SSPL) v1**
(not an OSI-approved open-source license). Full license text and third-party
notices are included inside the image at `/usr/share/doc/mongodb/LICENSE-Community.txt`
and `/usr/share/doc/mongodb/THIRD-PARTY-NOTICES`.

If you offer MongoDB as a managed service to third parties, review Section 13 of
the SSPL-1.0 for your source-release obligations. Upstream source is available
at https://github.com/mongodb/mongo.

## Quick start

```sh
jerboa run jerboa/mongodb:9.0 -p 127.0.0.1:27017:27017
```

## Persistent data

Mount a Jerboa volume on `/data/db`:

```sh
jerboa volume create mongodata --size 2G
jerboa run jerboa/mongodb:9.0 -v mongodata:/data/db -p 127.0.0.1:27017:27017
```

## Custom configuration

Build on top of `jerboa/mongodb` with `from`:

```toml
from = "jerboa/mongodb:9.0"

[[copy]]
src = "mongod.conf"
dst = "/etc/mongod.conf"

[program]
args = ["--config", "/etc/mongod.conf"]
```
