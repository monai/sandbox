# sandbox

Debian `trixie-slim` coding-agent container.

## Build

`base` contains Rex, tmux, SSH, Docker with Compose, and basic system tools. The internal
`dev` stage adds shared development tools. `slim` adds coding agents and
Vim. `full` adds Chromium and compilers. The three image targets share the
sandbox entrypoint, run as `agent`, and default to `sleep infinity`.

```sh
docker buildx bake            # all
docker buildx bake slim   # one
```

## Run

```sh
docker run --rm -it -v "$PWD:/workspace" sandbox:slim bash -l
```

```sh
docker run --rm -it -e TERM_PROGRAM=$TERM_PROGRAM -v agent-home:/home/agent -v "$PWD:/workspace" sandbox:slim bash -l
```

## Rex over SSH

Mount an existing file readable by `agent` with one SSH public key per line.
Each key grants access to `agent`, which has passwordless sudo.

```sh
docker run --rm -it -p 127.0.0.1:2222:22 \
  -v "$HOME/.ssh/id_ed25519.pub:/run/sandbox/ssh/authorized_keys:ro" sandbox:slim
# In another terminal
rex -S ssh://agent@127.0.0.1:2222 ls
```

For a VM, use its address and SSH port (default 22). Preserve
`/etc/ssh/ssh_host_ed25519_key` to keep the same host identity across launches.

## Docker context VM

Use `sandbox:base`, `sandbox:slim`, or `sandbox:full` for a remote Docker
context. The shared entrypoint starts Docker when `/storage` is mounted and
stores Docker and containerd data under `/storage/docker` and
`/storage/containerd`. It starts SSH when a public key file readable by
`agent` is mounted at `/run/sandbox/ssh/authorized_keys`. Forward SSH to
guest port 22.

For example, to run the image as a privileged container **inside a dedicated
Linux VM** with Docker already installed, run this on the VM:

```sh
docker run -d --name docker-vm --privileged -p 2222:22 \
  --mount "type=bind,src=$HOME/authorized_keys,dst=/run/sandbox/ssh/authorized_keys,readonly" \
  --mount type=volume,src=docker-vm-storage,dst=/storage \
  sandbox:base
```

From your workstation, use the same SSH address for both clients:

```sh
docker context create rex-vm --docker 'host=ssh://agent@vm-host:2222'
docker --context rex-vm ps
rex -S ssh://agent@vm-host:2222 new inspect
rex -S ssh://agent@vm-host:2222 run -s inspect --keep-open -- docker ps
rex -S ssh://agent@vm-host:2222 run -s inspect --keep-open -- ps aux
```

Both Docker commands use the guest's Docker socket. Access through `agent`
grants root-level control of the guest. To preserve SSH host identity when
replacing the image, provide the same private host key at
`/etc/ssh/ssh_host_ed25519_key`.
