# 13. The DevOps lab

A two-node Kubernetes cluster ([k3s](https://k3s.io)) and a Git forge with CI
([Forgejo](https://forgejo.org) and its Actions runner) on the `devops` segment, for DevOps
practice. The forge's CI deploys into the cluster: its first workload is a Prometheus and
Grafana stack that watches k3s itself ([below](#deploy-from-ci-the-monitoring-stack)). No certificate depends on it: the `Cyber-Career` plan dropped the CKS on
13 September 2026 and keeps the CKA only as a line already on the CV
([08](08-roadmap.md#phase-2-devops-devops-segment-internet-allowed)).

Everything is code. The VMs come from the Debian 13 cloud image, not from an OVA. k3s and
Forgejo come from their release binaries, checked by SHA-256.

| Guest | VMID | Node | Address | Size | Role |
|---|---|---|---|---|---|
| `k3s1` | 2001 | `pve1` | `10.10.20.11` | 2 cores, 2 GB, 20 GB | k3s server |
| `k3s2` | 2002 | `pve2` | `10.10.20.12` | 2 cores, 2 GB, 20 GB | k3s agent |
| `forge` | 2003 | `pve2` | `10.10.20.20` | 2 cores, 2 GB, 40 GB | Forgejo + Actions runner |

The sizes are k3s's documented minimum for a server, "2 cores" and "2 GB"
([requirements](https://docs.k3s.io/installation/requirements)). An agent needs only
"1 core" and "512 MB", but workloads need room. `devops` has internet access for container
images and packages, and only your LAN reaches it, through `labgw`
([02](02-network.md#the-gateways-policy)).

## Where it is declared

- **`config/lab.yml`:** the `devops` entry in `gateway.nets`, and `labs.devops.vms` with
  `cloud_init: true`. That flag makes `terraform/cloud_vms.tf` build the VM from the
  cloud image with cloud-init.
- **`ansible/inventory/hosts.yml`:** the `devops` group, with children `k3s_server` and
  `k3s_agents`, holds the addresses. cloud-init sets them, and labgw publishes them as
  `k3s1.lab.home.arpa` and `k3s2.lab.home.arpa`.
- **`ansible/roles/k3s`:** installs k3s without piping an installer into `sh`:
  - the binary from the GitHub release, checked against its `sha256sum-amd64.txt`;
  - the systemd unit k3s's own install script writes;
  - `/etc/rancher/k3s/config.yaml`, which k3s reads on start ("CLI arguments map to their
    respective YAML key", [configuration](https://docs.k3s.io/installation/configuration)).

  The pinned version, `v1.36.5+k3s1`, is what k3s's stable channel pointed to in
  October 2026.

To add a node, add an entry to `labs.devops.vms` and a host under `k3s_agents`, then run
`make apply` and `make devops`.

## Build it

After the first `make apply` (which creates both VMs, stopped):

```sh
make control                     # ssh names for k3s1 and k3s2, from the inventory
make lab LAB=devops CMD=start
ssh k3s1 true; ssh k3s2 true     # accept each host key once
make devops                      # security updates, then k3s: server first, then the agent
export KUBECONFIG=~/.config/lab/kubeconfig
kubectl get nodes                # k3s1 and k3s2, Ready
make stack                       # push k8s/monitoring to the forge; its CI deploys it
```

- **The kubeconfig is the cluster's admin credential.** `make devops` copies k3s's
  `/etc/rancher/k3s/k3s.yaml` to `~/.config/lab/kubeconfig` (0600), pointed at `k3s1`. k3s's
  docs say to "replace the value of the `server` field with the IP or name of your K3s
  server", and they warn that k3s refreshes the certificates in that file on startup. If
  `kubectl` starts failing on certificates, run `make devops` again to refresh the copy.
- **The Mac needs a route** to `10.10.20.0/24` via `labgw`
  ([02](02-network.md#reaching-the-lab-from-the-mac)).
- **kubectl** is in the Brewfile (`kubernetes-cli`).
- **`make tui`** shows the lab in its Labs tab and the Kubernetes API (`k3s1:6443`) in Apps.

## The forge

`forge` runs Forgejo **v15.0.10**, the LTS line ("supported until 15 July 2027",
[forgejo.org/releases](https://forgejo.org/releases/)), with SQLite. Its Actions runner,
v13.2.0, runs on the same VM. Both binaries' `.asc` signatures were checked against
Forgejo's release key `EB114F5E6C0DC2BCDD183550A4B61A2DC5923710`
([download page](https://forgejo.org/download/)) before their SHA-256 was pinned. `ansible/roles/forgejo` follows
Forgejo's [binary installation guide](https://forgejo.org/docs/v15.0/admin/installation/binary/):
a `git` user, `/var/lib/forgejo`, `/etc/forgejo/app.ini`, and Forgejo's own systemd unit.

- **No secret in a config file or on a command line.**
  - Forgejo's `SECRET_KEY`, `INTERNAL_TOKEN` and `JWT_SECRET` are generated once, on the VM.
    Each is stored in a file (root:git, 0640), and `app.ini` points at them with the `*_URI`
    keys. So `app.ini` holds no secret, and Forgejo never needs to write it.
  - Registration is off (`DISABLE_REGISTRATION`): accounts come from the admin.
- **The first admin** is `labadmin`. Forgejo generates its password (`--random-password`),
  and `make devops` saves it to `~/.config/lab/forgejo-admin-password` (0600) on the Mac.
  Forgejo does **not** make this account change it at first login: its source forces that
  on created users except "the first admin being created"
  ([`cmd/admin_user_create.go`](https://codeberg.org/forgejo/forgejo/src/tag/v15.0.10/cmd/admin_user_create.go)),
  and the role passes `--must-change-password=false` so that stays true. Change it yourself,
  under Settings → Account.
- **The runner** is registered offline, the way Forgejo's
  [registration docs](https://forgejo.org/docs/v15.0/admin/actions/registration/) describe
  for automated setups:
  - The shared 40-hex secret is generated on the VM and kept in two copies, one readable by
    Forgejo and one by the runner. Forgejo reads its copy with `--secret-file`, the runner
    through `token_url`.
  - The runner is global and offers one label, `docker`. Jobs run in Docker containers from
    `node:lts-trixie`, without the Docker socket mounted (`docker_host: "-"`).
  - The `runner` user is in the `docker` group, which is root on that VM. That's one more
    reason the forge lives on a lab segment.

Open **`http://10.10.20.20:3000/`** from the Mac and log in as `labadmin`. To try CI,
create a repository with `.forgejo/workflows/hello.yml`:

```yaml
on: [push]
jobs:
  hello:
    runs-on: docker
    steps:
      - uses: actions/checkout@v4   # resolved from data.forgejo.org, Forgejo's default
      - run: uname -a && ls
```

`make tui` shows Forgejo's health check (`/api/healthz`) under Apps.

## Deploy from CI: the monitoring stack

A push to the forge deploys into k3s. The first thing deployed is the cluster's own
monitoring: Prometheus and Grafana, from plain manifests in
[`k8s/monitoring`](../k8s/monitoring). This is separate from `obs`
([10](10-observability.md)), which watches Proxmox and the lab's logs from outside the
cluster and keeps running when the DevOps lab is stopped.

```mermaid
flowchart LR
  mac["Mac<br/>make stack"]
  subgraph forge["forge · 10.10.20.20"]
    repo["labadmin/monitoring<br/>secret KUBECONFIG"]
    runner["Actions runner<br/>(Docker job)"]
  end
  subgraph k3s["k3s · namespace monitoring"]
    prom["Prometheus"]
    grafana["Grafana :30300"]
  end
  mac -- "git subtree push" --> repo
  repo -- "on push to main" --> runner
  runner -- "kubectl apply -k<br/>as ci-deploy" --> k3s
  prom --> grafana
  mac -- "http :30300" --> grafana
```

**Who may do what.** CI holds as little as it can:

| Piece | Made by | What it can do |
|---|---|---|
| Namespace `monitoring` | `make devops` (`ansible/roles/k3s`) | Enforces Pod Security `baseline`: no privileged containers, host namespaces or hostPath volumes ([Pod Security Standards](https://kubernetes.io/docs/concepts/security/pod-security-standards/)) |
| ServiceAccount `ci-deploy` | `make devops` | The built-in `edit` role, bound in `monitoring` only: "read/write access to most objects in a namespace", not its roles or role bindings ([RBAC](https://kubernetes.io/docs/reference/access-authn-authz/rbac/#user-facing-roles)) |
| Its kubeconfig | `make devops` | Built from a long-lived token Secret ([Secrets](https://kubernetes.io/docs/concepts/configuration/secret/#serviceaccount-token-secrets)) and stored as the repository's Actions secret `KUBECONFIG`. It is written nowhere else |
| ServiceAccount `prometheus` | `make devops` | Reads nodes, pods, services, endpoints and `/metrics` cluster-wide, from Prometheus's own [`rbac-setup.yml`](https://github.com/prometheus/prometheus/blob/v3.13.6/documentation/examples/rbac-setup.yml). CI cannot create cluster roles, so Ansible does |
| Secret `grafana-admin` | `make devops` | Grafana's admin password, generated once into `~/.config/lab/k3s-grafana-admin-password` (0600) on the Mac |
| Deployments, Services, ConfigMaps, the volume claim | the forge's CI | Everything in `k8s/monitoring` |

- **The admin kubeconfig never goes to the forge.** A leaked `KUBECONFIG` secret changes
  one namespace. It can also run pods as `prometheus` there, and so read what Prometheus
  reads: the `edit` role "allows accessing Secrets and running Pods as any ServiceAccount
  in the namespace". That's why `prometheus` gets no `nodes/proxy`: the Kubernetes docs
  warn that **get** on it "is not a read-only permission"
  ([kubelet authorization](https://kubernetes.io/docs/reference/access-authn-authz/kubelet-authn-authz/#kubelet-authorization)).
  Prometheus scrapes each kubelet directly, as `nodes/metrics`.
- **Forgejo's side goes through its API**, because its CLI has no command for
  repositories or secrets. `make devops` generates a token for `labadmin` once
  (`forgejo admin user generate-access-token`, scopes `write:user,write:repository`),
  keeps it in `/etc/forgejo/api_token` on the forge (root only), creates the private
  repository `labadmin/monitoring` and writes the secret. The token shows under
  `labadmin`'s Settings → Applications as `make-devops-<time>`.
- **The secret is rewritten on every full `make devops`**, so a new kubeconfig reaches the
  forge by itself. A run limited to the forge (`--limit forgejo`) leaves it alone: the
  kubeconfig is read from the k3s server in the same run.

**Deploy it:**

```sh
make devops        # the namespace, both accounts, the repository and its secret
make stack         # git subtree push of k8s/monitoring → labadmin/monitoring, main
```

`make stack` pushes commits only, and git asks for `labadmin`'s password. Watch the run
under Actions in the repository, then open **`http://10.10.20.11:30300/`** (either node
answers) and log in as `admin` with the password from
`~/.config/lab/k3s-grafana-admin-password`. The dashboard is in the *k3s* folder.

The workflow ([`deploy.yml`](../k8s/monitoring/.forgejo/workflows/deploy.yml)) downloads
`kubectl` and checks its SHA-256, writes the secret to a 0600 file inside the job's
container, runs `kubectl apply -k .` and waits for both rollouts.

**What runs:**

| | Version | Notes |
|---|---|---|
| Prometheus | 3.13.6, the LTS line, "Supported" until 2027-07-31 ([release cycle](https://prometheus.io/docs/introduction/release-cycle/)) | Scrapes the API server, the kubelets and their cAdvisor, after Prometheus's [Kubernetes example](https://github.com/prometheus/prometheus/blob/v3.13.6/documentation/examples/prometheus-kubernetes.yml). 7 days or 4 GB of data on a `local-path` volume. Reachable inside the cluster only (it has no login): `kubectl -n monitoring port-forward service/prometheus 9090` |
| Grafana | 13.3.2 | Data source and dashboard provisioned from the repository; NodePort 30300. No volume: change dashboards in `k8s/monitoring/dashboards`, not in the UI |

- **Both images are pinned by digest** in `kustomization.yaml`. quay.io has Prometheus
  v3.13.6 only as `v3.13.6-distroless`, so that's the variant.
- **TLS to the kubelets is verified.** k3s signs each kubelet's serving certificate with
  the cluster's server CA and puts the node's addresses in it
  ([`handlers.go`](https://github.com/k3s-io/k3s/blob/v1.36.5%2Bk3s1/pkg/server/handlers/handlers.go)),
  and that CA is the one mounted into every pod.
- **Memory is an estimate.** Prometheus may use up to 768 MiB and Grafana 512 MiB
  (Grafana's "Minimum recommended memory: 512 MB"), on nodes with 2 GB each. The API server's
  histogram buckets are dropped at scrape time to keep Prometheus small. Measure on the
  first run: `kubectl -n monitoring top pod`.
- **A changed config file rolls the pod.** kustomize names each ConfigMap after a hash of
  its content. The old ConfigMaps stay behind; `kubectl -n monitoring get configmap` lists
  them.

To deploy something else the same way, it has to live in `monitoring` or get a namespace
and deploy account of its own: `k3s_ci_namespace` and `k3s_ci_service_account` in
`ansible/roles/k3s/defaults/main.yml` describe one.

## Day to day

```sh
make lab LAB=devops CMD=stop                  # free 6 GB for another lab
make lab LAB=devops CMD=snapshot NAME=clean   # with the lab stopped
```

**Memory.** The three VMs take 6 GB together. The WALLIX lab needs most of the cluster
([06](06-wallix-lab.md)), so run one of them at a time.

**Upgrades:**
- **k3s:** set `k3s_version` and `k3s_sha256` in `ansible/roles/k3s/defaults/main.yml`, from
  the new release's `sha256sum-amd64.txt`.
- **Forgejo or its runner:** set the version and `_sha256` in
  `ansible/roles/forgejo/defaults/main.yml`, after checking the new binary's `.asc` against
  the release key.

Then run `make devops`. The binaries are replaced and the services restart.

- **kubectl in the workflow** follows k3s: it "is supported within one minor version (older
  or newer) of `kube-apiserver`"
  ([version skew policy](https://kubernetes.io/releases/version-skew-policy/#kubectl)). Set
  `KUBECTL_VERSION` and `KUBECTL_SHA256` in `k8s/monitoring/.forgejo/workflows/deploy.yml`
  from `https://dl.k8s.io/release/<version>/bin/linux/amd64/kubectl.sha256`.
- **Prometheus or Grafana:** set the image's digest in `k8s/monitoring/kustomization.yaml`,
  commit, `make stack`.

**Logs:** `devops` is a routed net, so its guests may send syslog and OTLP to `obs`
([10](10-observability.md)).

**Backups:** none yet. The VMs rebuild from code, but the forge's repositories live in
`/var/lib/forgejo`: add the `devops` pool to `nas.backup.pools` once the NAS is on, or
push them somewhere else too.

## Not yet

- Alert rules in the stack's Prometheus, and the pods' logs (they stay on the nodes).
- A node per physical machine once `pve3` exists.

## Tested so far

Offline only:
- The OpenTofu plan builds both VMs with their inventory addresses, an image on each node,
  and labgw's `eth4`.
- The gateway templates render `devops` with DHCP, DNS, internet and the collector rules,
  and the host records.
- The role's `get_url` downloaded the pinned release and its checksum matched. The server and
  agent configs and units rendered as expected, the agent with the server's address and
  token, and the kubeconfig's server field was rewritten.
- Forgejo's `app.ini`, both units and the runner config rendered, and the runner config
  parses as YAML. The role's parsing was checked against output in the formats of Forgejo's
  v15 source (`admin user list`, `admin user create --random-password`): it tells
  `labadmin` from `labadmin2`, and it keeps a password with quotes and spaces intact.
  Forgejo's binaries are Linux-only, so they have not run here.
- The CI namespace's manifests render and parse, and `kubectl config view` accepts the
  deploy kubeconfig built from a stub token Secret.
- The role's API tasks ran against a stub HTTP server: the repository call (201, then 409)
  and the secret call (201, then 204), with the token in the `Authorization` header.
- `kubectl kustomize k8s/monitoring` builds the nine objects, and every generated
  ConfigMap's content parses.
- `make stack` against a local bare repository: `main` has `kustomization.yaml` and
  `.forgejo/workflows/deploy.yml` at its root.

Not checked at all: the manifests against a Kubernetes API (kubectl's dry run needs one),
`prometheus.yml` with `promtool`, the dashboard's queries against real data, and the
workflow in a runner.

Not yet run on the VMs.
