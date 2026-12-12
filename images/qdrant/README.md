# Qdrant

[Qdrant](https://qdrant.tech/), the vector database, as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create qdrant-data --size 10G
jerboa run jerboa/qdrant --network app -p 127.0.0.1:6333:6333 -v qdrant-data:/var/lib/qdrant/storage
curl http://127.0.0.1:6333/collections
```

- **API:** REST on port 6333 and gRPC on port 6334. The web dashboard is not
  included.
- **Data:** `/var/lib/qdrant/storage`, snapshots in `/var/lib/qdrant/snapshots`. Mount a
  volume on `/var/lib/qdrant/storage` to keep collections across VMs.
- **Access:** no API key. Set one with `-e QDRANT__SERVICE__API_KEY=...`, or
  publish the ports on `127.0.0.1` only.
- Telemetry is off (`QDRANT__TELEMETRY_DISABLED`).

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- Everything Qdrant reads from `QDRANT__*`: `-e QDRANT__SERVICE__API_KEY=...` for an API key, `-e QDRANT__SERVICE__HTTP_PORT=...`.
- Collections: a volume on `/var/lib/qdrant/storage`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Built from [`images/qdrant`](https://github.com/AitorConS/jerboa-images/tree/main/images/qdrant)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/qdrant` shows it.
