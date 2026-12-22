# PHP

Official PHP CLI/server base image for Jerboa unikernels (`linux/amd64` and `linux/arm64`).

## Usage

Create a `unikernel.toml` in your PHP project:

```toml
from = "jerboa/php:8.4"

[[copy]]
src = "public"
dst = "/app"

[program]
args = ["-S", "0.0.0.0:8080", "-t", "/app"]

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

- `8.4`, `8.4.29`, `8`, `latest`
- `8.3`, `8.3.38`
