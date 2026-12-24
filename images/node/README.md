# Node.js

Official Node.js base image for Jerboa unikernels (`linux/amd64` and `linux/arm64`).

## Usage

Create a `unikernel.toml` in your Node.js project:

```toml
from = "jerboa/node:22"

[build]
lang = "node"
entrypoint = "index.js"

[run]
memory = "256M"
ports = ["8080:8080"]
```

Then build and run:

```sh
jerboa build . --name myapp
jerboa run myapp -p 8080:8080
```

## Tags

- `24`, `24.24`, `24.24.0`, `latest` (Node.js 24 LTS)
- `22`, `22.24`, `22.24.0` (Node.js 22 LTS)
