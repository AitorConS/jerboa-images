# SeaweedFS

[SeaweedFS](https://github.com/seaweedfs/seaweedfs), the distributed file and object store, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create seaweedfs-data --size 20G
jerboa run jerboa/seaweedfs --network app -v seaweedfs-data:/data \
  -p 127.0.0.1:8888:8888 -p 127.0.0.1:8333:8333
curl -F file=@notes.txt http://127.0.0.1:8888/docs/
```

- **One process** runs the master (port 9333), a volume server (port 8080),
  the filer (port 8888) and the S3 gateway (port 8333).
- **Data:** `/data`. Mount a volume there to keep files across VMs.
- **Access:** no authentication: publish the ports on `127.0.0.1`, or only
  on a private network. Volume servers advertise `127.0.0.1`, so clients
  that follow volume locations must run on the same host.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Data: a volume on `/data`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Building an image of your own from the same package changes S3 credentials (`-s3.config`), sizes and ports (arguments). Start from this image's [`unikernel.toml`](https://github.com/AitorConS/jerboa-images/tree/main/images/seaweedfs) and its `rootfs/` (over this repository's `base/rootfs/`), with `@VERSION@` and `@PACKAGE_VERSION@` replaced by the version (for example `seaweedfs:4.51-1`):

```toml
[build]
lang = "raw"
pkg_source = "jerboa"
pkgs = ["seaweedfs:4.51-1"]
dirs = ["/data", "/tmp"]
disk_size = "512M"

[program]
path = "seaweedfs"
args = ["server", "-dir=/data", "-ip=127.0.0.1", "-ip.bind=0.0.0.0", "-filer", "-s3", "-master.volumeSizeLimitMB=128", "-volume.max=8"]

[run]
memory = "512M"
```

```sh
jerboa build . --name my-seaweedfs
```

Built from [`images/seaweedfs`](https://github.com/AitorConS/jerboa-images/tree/main/images/seaweedfs)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/seaweedfs` shows it.
