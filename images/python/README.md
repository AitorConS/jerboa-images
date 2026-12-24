# Python

Official CPython base image for Jerboa unikernels (`linux/amd64` and `linux/arm64`).

## Usage

Create a `unikernel.toml` in your Python project:

```toml
from = "jerboa/python:3.12"

[build]
lang = "python"
entrypoint = "main.py"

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

- `3.14`, `3.14.11`, `3`, `latest`
- `3.13`, `3.13.18`
- `3.12`, `3.12.16`
