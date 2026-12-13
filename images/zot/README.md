# zot

[zot](https://zotregistry.dev/), the OCI-native container image registry, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create zot-data --size 20G
jerboa run jerboa/zot --network app -p 127.0.0.1:5000:5000 -v zot-data:/var/lib/registry
oras push 127.0.0.1:5000/hello:v1 README.md
```

- **Storage:** `/var/lib/registry`, with deduplication and garbage
  collection. Mount a volume there to keep images across VMs.
- **Configuration:** `/etc/zot/config.json`; mount your own on `/etc/zot` for
  authentication, TLS or extensions.
- **Access:** no authentication or TLS: publish the port on `127.0.0.1` only.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- The configuration (with authentication through an htpasswd file next to it): a volume on `/etc/zot` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).
- Images: a volume on `/var/lib/registry`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Built from [`images/zot`](https://github.com/AitorConS/jerboa-images/tree/main/images/zot)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/zot` shows it.
