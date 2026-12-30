# Certification lab execution order

Select a certification profile and its inventory. Kubernetes profiles prepare
the functional cluster before their selected components; Linux profiles prepare
an isolated Linux guest. Run one certification environment at a time.

The repository provides 15 Kubernetes profiles plus LFCS and LFCA. For
[CNPE on Pluralsight](practical-labs.md#cnpe-on-pluralsight), start with
Kubernetes 1.37 and add one exercise group at a time. Use the full CNPE
profile when you want its complete set of prerequisites on one cluster.

## Base cluster

For a base-only Kubernetes lab, run from the repository root with the selected
inventory. Certification entry points include this step automatically:

```bash
ansible-playbook -i setup/inventory setup/kube_cluster.yml
kubectl get nodes
kubectl get pods -A
```

The base playbook installs containerd, kubeadm, kubelet, control-plane kubectl,
one CNI, and CoreDNS. It joins workers, fetches credentials, and checks node
readiness, inventory addresses, Kubernetes minor, network rollout, and DNS
rollout. A fresh bootstrap with two workers also tests DNS and cross-worker
service traffic using temporary pods. Shell frameworks, metrics, GitOps, dashboards, and security add-ons
are separate opt-in playbooks.

This example uses the local inventory and defaults to Kubernetes 1.37 with
Calico. **CAPA and CCA use 1.36.** CCA uses Cilium. Check the
[version and CNI table](compatibility.md#cluster-selection) first.

For cloud labs, supply `-i inventories/pluralsight.ini` to the cluster and
add-on playbooks. Follow the [Pluralsight setup](../README.md#pluralsight-lab)
for authentication. The VM creation and destruction commands below apply
only to local Vagrant labs.

## Select the certification

### Create a fresh local lab

**A fresh run deletes every managed lab VM and its writable disks.** It
creates only the guests selected by the inventory, then configures and
tests the profile. The controller tools and cached base boxes are shared.

On WSL, follow the [Windows launcher steps](../README.md#create-a-fresh-lab-from-wsl).
Use `-Certifications ckad` for CKAD. The launcher selects dedicated inventories
for CCA, LFCS and LFCA. In a comma-separated list, each fresh lab replaces
the preceding one.

On macOS or an already configured Hyper-V host, run the fresh playbook
directly with the matching inventory and profile.

```bash
ansible-playbook -i setup/inventory setup/fresh_certification.yml -e @profiles/certifications/ckad.yml
```

### Configure an existing lab

Use `setup/certification_lab.yml` on running, SSH-accessible hosts. It
prepares clients, builds or checks the base cluster, installs the profile's
components and runs its functional checks. For Linux it prepares the selected
guest and runs the Linux checks.

```bash
ansible-playbook -i setup/inventory setup/certification_lab.yml \
  -e @profiles/certifications/ckad.yml
```

To reset Kubernetes on existing hosts, add `-e rebuild_lab=true` only when
you intend to discard the cluster state. For a routine cloud restart, use
the [resume command](practical-labs.md#resume-after-each-four-hour-stop).

Both fresh and existing-environment entry points validate the selection before
changing hosts. Preview the same checks locally with:

```bash
ansible-playbook -i setup/inventory setup/validate_profile.yml \
  -e @profiles/certifications/ckad.yml
```

Use `inventories/cca.ini` for the two-cluster CCA lab, `inventories/ha.ini` for
the optional CKA HA lab, and the corresponding Linux inventory for LFCS/LFCA.
The existing-environment entry point routes these topologies automatically.
Use `-e run_certification_checks=false` for installation-only reconciliation;
the matching test playbook runs the functional checks separately.

### Profile installation order

The table lists the steps after base setup. [Component selection](../setup/addons/certification_components.yml)
installs storage before monitoring, then processes the remaining components
in the order defined by `native_stack_components` in [common.yml](../setup/vars/common.yml).

| Certification | Prerequisites and component order | Practice focus |
| --- | --- | --- |
| KCNA — Kubernetes and Cloud Native Associate | None | Architecture, declarative workloads, service discovery, self-healing, batch workloads, cloud native concepts. |
| KCSA — Kubernetes and Cloud Native Security Associate | API audit logging | RBAC, Pod Security Admission, NetworkPolicy, secure workload configuration, audit events, threat models. |
| CKA — Certified Kubernetes Administrator | Metrics → dynamic storage → Traefik Ingress and Gateway API | Administration, etcd backup and restore, scheduling, storage, networking, troubleshooting. HA is a separate opt-in topology. |
| CKAD — Certified Kubernetes Application Developer | Worker Buildah → metrics → dynamic storage → Traefik Ingress and Gateway API | Image building, application configuration, probes, multi-container pods, Secrets, Jobs, volumes, routes, updates and rollback. |
| CKS — Certified Kubernetes Security Specialist | Controller supply-chain clients → worker Buildah → AppArmor → gVisor → Falco → kube-bench → Istio → audit logging → Traefik | Least privilege, host and runtime security, sandboxing, admission, isolation, audit, mTLS and supply-chain exercises. |
| PCA — Prometheus Certified Associate | Argo CD → kube-prometheus-stack | Instrumentation, ServiceMonitor, PromQL, recording rules, alerts, Alertmanager and Grafana. |
| ICA — Istio Certified Associate | Istio → Bookinfo | Traffic routing, gateways, subsets, mTLS, authorization and mesh troubleshooting. |
| CCA — Cilium Certified Associate | Cilium at bootstrap, using the Kubernetes 1.36 profile | Policy, connectivity, Hubble, ClusterMesh and BGP. Additional mesh networking must use distinct cluster identities and address ranges. |
| CAPA — Certified Argo Project Associate | Argo CD → Workflows → Rollouts → Events with JetStream | GitOps reconciliation, workflow DAGs, blue/green revisions, webhook-triggered Jobs. |
| CGOA — Certified GitOps Associate | Argo CD | Pinned Git sources, reconciliation, drift recovery, desired state and delivery principles. |
| CBA — Certified Backstage Associate | Backstage with a local SQLite lab database | Catalog ingestion, ownership, software templates, plugin and frontend development, TechDocs and integrations. |
| OTCA — OpenTelemetry Certified Associate | OpenTelemetry Collector | OTLP receivers, processors, logs, metrics, traces, API/SDK instrumentation and telemetry debugging. |
| KCA — Kyverno Certified Associate | Kyverno controllers and matching controller-side CLI | Mutation, validation, CEL policies, generation, image verification and policy testing. |
| CNPA — Cloud Native Platform Engineering Associate | Argo CD → Backstage | Developer portal, self-service, GitOps delivery, platform concepts and governance. |
| CNPE — Certified Cloud Native Platform Engineer | Controller supply-chain clients → worker Buildah → metrics → Argo CD → Istio → storage → monitoring → audit logging → Traefik → Workflows → Rollouts → Collector → Kyverno → Crossplane → Backstage | Platform APIs, delivery, self-service, operations, observability, security and policy. [CNPE readiness test](practical-labs.md#cnpe-readiness-test) using Kubernetes 1.37. |
| LFCS — Linux Foundation Certified System Administrator | Dedicated AlmaLinux guest; no Kubernetes | SELinux, users/ACLs, services, time, packages, networking, LVM/filesystems, containers, libvirt and recovery. |
| LFCA — Linux Foundation Certified IT Associate | Dedicated Ubuntu 24.04 LTS guest; no Kubernetes | Learning environment for the knowledge-based exam: Linux, APT/dpkg, services, networking, security, Git, containers, cloud and project-management concepts. |

Automated checks exercise specific behavior and record their scope in ignored
`artifacts/certification-results/` files. They do not replace the study and
troubleshooting exercises in the official curricula. Installing a component
alone does not demonstrate mastery of its exam domains.

### Optional CKA high availability lab

The normal home lab has one control plane and two workers. HA provisioned with
`inventories/ha.ini` uses three control planes and one worker, with an API proxy
on the worker. The two extra control planes use 2 CPUs and 2 GB each; Vagrant
stops worker-02 while they are needed. Do not start this topology for another
certification unless an exercise explicitly needs it.

From WSL, run the Hyper-V helper with
`-Inventory inventories/ha.ini -LabPlaybook setup/hosts/ha_lab.yml` in addition
to the WSL arguments shown in the README. Then build or rebuild the CKA profile
with `-i inventories/ha.ini`. Its checks include loss of the primary API server
and etcd process, an API write through the surviving quorum, and recovery.

To return to the usual topology, run the helper with
`-Inventory inventories/ha.ini -LabPlaybook setup/hosts/ha_cleanup.yml`.
This resets the HA cluster while its etcd members are reachable, removes the
API proxy, and destroys only the two extra control planes and their disks.
Run the helper with `-LabPlaybook setup/hosts/vagrant.yml` to restore the three
main VMs, then select the next certification profile with `rebuild_lab=true`.

### LFCS and LFCA Linux guests

Use [the Linux guide](linux-certifications.md#prepare-and-connect) to start an
individual guest, connect over SSH and run its checks. The targeted playbook
stops the three main Kubernetes VMs and preserves the other Linux guest.

| Area | LFCS on AlmaLinux | LFCA on Ubuntu Server |
| --- | --- | --- |
| Packages | `dnf`, `rpm` | `apt`, `dpkg` |
| Apache service | `httpd` | `apache2` |
| Network configuration | NetworkManager / `nmcli` | Netplan with the configured network backend |
| Default mandatory access control | SELinux | AppArmor; this does not replace SELinux practice |

## Recipes

Pass the selected inventory to each command, and run the listed files in order.

### Kubernetes administration and development

The CKA and CKAD profiles include Metrics Server, dynamic storage and Traefik.
On a base-only cluster, install Metrics Server for `kubectl top` and autoscaling.

```bash
ansible-playbook setup/addons/certification_addons.yml -e install_metrics_server=true
```

Kubelet serving certificates must be trusted by metrics-server. For a lab that
explicitly needs insecure serving-certificate verification, also pass
`-e metrics_server_insecure_tls=true`.

### Cilium

Choose Cilium when creating a **new** lab. The pinned release currently requires
the Kubernetes 1.36 profile. Have Helm installed on the controller:

```bash
ansible-playbook setup/kube_cluster.yml \
  -e @profiles/kubernetes-1.36.yml -e cni_plugin=cilium
```

Do not run this against an existing Calico cluster. Changing CNI requires a
separate migration or a deliberately rebuilt lab. Do not downgrade an existing
Kubernetes 1.37 cluster by selecting the 1.36 profile.

### GitOps and Prometheus

```bash
ansible-playbook setup/addons/argocd_install.yml
# Run only for monitoring exercises:
ansible-playbook setup/addons/prometheus_stack_simple.yml
```

Gitea is optional: use an existing Git service if it suits the exercise. Rancher
is also optional; it is not a dependency of these certification paths.

### Istio

```bash
ansible-playbook setup/addons/istio_install.yml
ansible-playbook setup/addons/bookinfo_deploy.yml
# Run only when demonstration dashboards are needed:
ansible-playbook setup/addons/istio_addons.yml
```

The sample dashboards are for mesh demonstrations. Configure a tracing provider
and workload instrumentation when the exercise needs tracing. Avoid installing
a second monitoring stack unless the exercise calls for it.

### Security

For standalone practice, select the command that matches the exercise.

```bash
ansible-playbook setup/security/apparmor.yml
# Sandboxed-runtime exercise:
ansible-playbook setup/security/gvisor.yml
# Runtime detection exercise:
ansible-playbook setup/security/falco_install.yml
# CIS assessment exercise:
ansible-playbook setup/addons/certification_addons.yml -e install_kube_bench=true
```

Installing a tool prepares the lab; it does not complete its certification
exercises or prove coverage of the full curriculum.

### Backstage development

The CBA profile provides a running portal, catalog and software template.
The [CBA curriculum](https://training.linuxfoundation.org/certification/certified-backstage-associate-cba/)
also requires local development, TypeScript, React, Material UI and plugin
customization. Use a separate application directory outside this repository
for those exercises. The Backstage 1.55.2 release uses app generator 0.9.2 and
supports Node.js 22 or 24:

```bash
ansible-playbook -i setup/inventory setup/hosts/controller_tools.yml \
  -e @profiles/certifications/cba.yml
mkdir -p "$HOME/backstage-practice"
cd "$HOME/backstage-practice"
# Choose practice-backstage when prompted for the application name:
npx --yes @backstage/create-app@0.9.2
cd practice-backstage
corepack yarn install
corepack yarn tsc
corepack yarn build:backend
corepack yarn start
```

Follow the [Backstage development guide](https://backstage.io/docs/getting-started/)
to change a React component, add frontend and backend plugins, register a catalog
location and build the application's container image. Keep generated bundles,
`node_modules`, local credentials and container images outside Git. The portal's
SQLite database and guest authentication are intended for disposable exercises;
use persistent storage and an appropriate identity provider for production.

### Telemetry and policy authoring

After the OTCA profile's HTTP and SDK-generated gRPC checks, instrument a small
application using the [OpenTelemetry language SDKs](https://opentelemetry.io/docs/languages/).
Carry trace context and baggage across two calls, compare sampling decisions,
correlate logs with spans, and change Collector transformations and error handling.
These exercises cover API and SDK behavior beyond accepting OTLP payloads.

For KCA, the checks exercise admission mutation, CEL denial and the controller's
`kyverno apply`, `test` and `jp` commands. Continue with generation, image
verification, background reports, policy exceptions, cleanup and metrics using
the [Kyverno guides](https://kyverno.io/docs/). Compare traditional policy types
with CEL policies before attempting an upgrade or high availability exercise.

## Controller clients

Full Kubernetes profiles run [controller tools](../setup/hosts/controller_tools.yml)
on WSL or macOS. The selective `setup/cnpe_tools.yml` workflow assumes you
have installed the clients needed for your exercise. Use the same clients
across labs with the selected Kubernetes context.
See [service access](../README.md#service-access) for initialized logins,
active UI endpoints and access refresh commands.

| Selected component | Controller clients |
| --- | --- |
| Full Kubernetes certification profile | `kubectl`, Helm and Crane |
| CKA, CKAD, CKS and CNPE practice | Kustomize |
| Argo CD | `argocd` and Kustomize |
| Argo Workflows | `argo` |
| Argo Rollouts | `kubectl argo rollouts`, from the official `argoproj/tap` |
| Istio | `istioctl` |
| Cilium | `cilium` and `hubble` |
| Kyverno | `kyverno` |
| Crossplane | `crossplane` |
| Backstage development | Node 24, npm, Corepack and Yarn 4 |
| CKS and CNPE supply-chain practice | Syft, Cosign, Trivy and KubeLinter |
| OpenTelemetry | `kubectl` for the Collector and SDK packages in the application being instrumented |
| Linux-only labs | SSH and Ansible on the controller; Linux administration tools inside the selected guest |

Kubernetes 1.37's client supports the 1.36 and 1.37 cluster profiles under the
[kubectl version-skew policy](https://kubernetes.io/releases/version-skew-policy/#kubectl).
Other client releases are pinned separately where their upstream release lines
differ from their controllers. The Argo CD CLI uses an Argo CD server login, or
core mode with a kubeconfig context whose namespace is `argocd`; a normal
Kubernetes context alone does not provide an Argo CD server login.

For a WSL application sending OTLP telemetry, forward the selected Collector:

```bash
kubectl -n opentelemetry port-forward service/otel-collector 4317:4317 4318:4318
```

Point the application's OTLP exporter at the appropriate localhost endpoint.
The Collector, mesh, policy and delivery controllers remain in the cluster.

## Resources and cleanup

To pause the local cluster overnight and resume the same environment, use the
README's [VM stop and start commands](../README.md#maintenance). These retain
VM disks and installed workloads. The node-draining maintenance playbook does
not power off VMs, and the fresh-certification entry point replaces them.

To finish a fresh certification lab, follow the README's
[WSL cleanup command](../README.md#destroy-the-lab-and-reclaim-disk-space).
It runs `setup/maintenance/lab_cleanup.yml` to destroy all managed guests and
their writable disks, remove lab caches and unused base boxes, and preserve
controller tools, the shared SSH key and verification reports. Use
`-LabPlaybook setup/maintenance/lab_cleanup.yml` in the launcher, without
`-Certifications`; the latter creates a fresh lab.

Keep the base cluster and one exercise stack active at a time. Measure VM RAM
and storage before adding observability or platform components. Use separate
labs when exercises require incompatible Kubernetes versions or CNIs.

To replace the current local certification environment with a clean minimal
Kubernetes cluster, run `setup/fresh_cluster.yml` with the home inventory. On
Windows, pass `-LabPlaybook setup/fresh_cluster.yml` to the
Hyper-V helper. This removes **all managed VMs and their writable disks**, recreates the
three main guests and verifies the functional base.

```bash
ansible-playbook setup/cluster/verify_cluster.yml
ansible-playbook setup/maintenance/space_cleanup.yml
```

Cleanup removes image-import staging files and cleans the APT cache when
automatic package updates are idle. It preserves
installed workloads and containerd data. Unused image pruning is opt-in with
`-e prune_unused_images=true` and may require later downloads.

Consult the [official certification catalog](https://www.cncf.io/training/certification/)
and [published curricula](https://github.com/cncf/curriculum) for current domains.
The [CKS requirements](https://training.linuxfoundation.org/certification/certified-kubernetes-security-specialist/)
and [CNPE instructions](https://docs.linuxfoundation.org/tc-docs/certification/important-instructions-cnpe)
provide the respective exam prerequisites and environment details.

## GitHub study guides

Use these exercises alongside the official curricula. Follow the profile's
installation order and [version settings](compatibility.md) for this lab.

| Guide | Practice focus |
| --- | --- |
| [Golden Kubestronaut](https://github.com/slauger/kubestronaut) | Cross-certification study material |
| [CNPE practice platform](https://github.com/rbstp/cnpe-exam-prep) | Platform APIs, delivery, operations and security |
| [CAPA](https://github.com/msahihi/CAPA-study-guide) | Argo CD, Workflows, Rollouts and Events |
| [KCNA](https://github.com/msahihi/KCNA-study-guide) | Kubernetes and cloud native fundamentals |
| [KCSA](https://github.com/msahihi/KCSA-study-guide) | Kubernetes and cloud native security |
| [LFCS multi-distribution lab](https://github.com/Zeukkari/lfcs-test-lab) | Linux administration across distributions |
