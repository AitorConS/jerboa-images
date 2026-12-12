# OpenBao

[OpenBao](https://openbao.org/), the secrets manager (a fork of HashiCorp Vault, under the MPL), as a [Jerboa](https://github.com/AitorConS/jerboa)
unikernel for linux/amd64 and linux/arm64.

```sh
jerboa network create app
jerboa volume create openbao-data
jerboa run jerboa/openbao --network app -p 127.0.0.1:8200:8200 -v openbao-data:/var/lib/openbao
export BAO_ADDR=http://127.0.0.1:8200
bao operator init
```

- **Storage:** integrated (Raft) storage in `/var/lib/openbao`, a single node.
  Mount a volume there: without one, every new VM starts uninitialized.
- **First start:** initialize it (`bao operator init`) and unseal it with
  the keys it prints, after every start. Keep the keys and the root token
  safe.
- **TLS is off** in `/etc/openbao/config.hcl`: publish the port on
  `127.0.0.1` only, or mount your own configuration with TLS on
  `/etc/openbao`.
- Memory locking (`mlock`) does not apply: a unikernel has no swap.
- **Known advisory:** OpenBao still depends, indirectly, on go-jose v3,
  affected by [GHSA-mgcc-cww5-fp2q](https://github.com/advisories/GHSA-mgcc-cww5-fp2q)
  (denial of service when parsing a JWK set with RSA keys). v3 has no fixed
  release; its v4, which OpenBao uses itself, is built at the fixed 4.1.6.

On Linux hosts, `jerboa stop` cannot yet ask the unikernel to shut down: it
ends the VM, so writes from the last few seconds before it may not have
reached the volume. Give it a few seconds after a write that must be kept.
The image's tests stop it that way on every platform.

## Customize

Without building again, besides the host port (`-p`), memory and CPUs:

- The server configuration (listener, TLS, storage): a volume with your `config.hcl` on `/etc/openbao` (made from a directory of yours with `jerboa volume create NAME --from-dir DIR`, in releases of Jerboa after 0.1.0).
- Root token and unseal keys come from `bao operator init`, kept with the data on the volume on `/var/lib/openbao`.

Variables that a container image's entry-point script reads (passwords, users) do not apply:
a unikernel runs the program only. Variables the program itself reads do.

Built from [`images/openbao`](https://github.com/AitorConS/jerboa-images/tree/main/images/openbao)
by GitHub Actions, tested on both platforms and signed with Sigstore:
`jerboa pull` checks the signature on its own, and
`jerboa registry verify jerboa/openbao` shows it.
