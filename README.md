# sandbox

Debian `trixie-slim` coding-agent container.

## Build

`base` contains Rex, tmux, SSH, Docker, and basic system tools. `docker-vm` runs
that runtime with the shared entrypoint. `dev` builds on `base` with
development tools and defaults to root. `slim` adds coding agents and
Vim. `full` adds Chromium and compilers.

```sh
docker buildx bake            # all
docker buildx bake slim   # one
```

## Run

```sh
docker run --rm -it -v "$PWD:/workspace" sandbox:slim
```

```sh
docker run --rm -it -e TERM_PROGRAM=$TERM_PROGRAM -v agent-home:/home/agent -v "$PWD:/workspace" sandbox:slim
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

`docker buildx bake docker-vm` builds `sandbox:docker-vm`, a minimal image with
Docker Engine, the Docker CLI, Rex, SSH, and basic process and network tools.
Mount persistent storage at `/storage` in the guest. The shared entrypoint
starts Docker when `/storage` is mounted and stores Docker and containerd data
under `/storage/docker` and `/storage/containerd`. Forward SSH to guest port 22
and provide an SSH public key file at
`/run/sandbox/ssh/authorized_keys` that is readable by `agent`.

For example, to run the image as a privileged container **inside a dedicated
Linux VM** with Docker already installed, run this on the VM:

```sh
docker run -d --name docker-vm --privileged -p 2222:22 \
  --mount "type=bind,src=$HOME/authorized_keys,dst=/run/sandbox/ssh/authorized_keys,readonly" \
  --mount type=volume,src=docker-vm-storage,dst=/storage \
  sandbox:docker-vm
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
