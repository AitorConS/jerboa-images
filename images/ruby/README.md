# Ruby

Official Ruby base image for Jerboa unikernels (`linux/amd64` and `linux/arm64`).

## Usage

Create a `unikernel.toml` in your Ruby project:

```toml
from = "jerboa/ruby:3.4"

[[copy]]
src = "app.rb"
dst = "/app.rb"

[program]
args = ["/app.rb"]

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

- `3.4`, `3.4.13`, `3`, `latest`
- `3.3`, `3.3.14`
