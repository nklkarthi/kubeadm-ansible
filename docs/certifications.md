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

The [CNCF curricula](https://github.com/cncf/curriculum) define the skills to
practise. The [CNPE exam instructions](https://docs.linuxfoundation.org/tc-docs/certification/important-instructions-cnpe#cnpe-exam-tools)
give examples of projects you may encounter. They do not prescribe one installer
for every task. Follow the task's instructions in the exam. Practise with
`kubectl` and YAML even when a project CLI is available.

The exam instructions list `kubectl` with Bash completion and a `k` alias,
`yq`, `curl`, `wget` and `man` on the designated SSH hosts. This lab runs
the project clients on your controller. CNPE adds `yq` there. For an
interactive Bash session with `bash-completion` loaded, use the
[kubectl quick reference](https://kubernetes.io/docs/reference/kubectl/quick-reference/)
to enable the shortcut for that session.

```bash
source <(kubectl completion bash)
alias k=kubectl
complete -o default -F __start_kubectl k
```

### Choose the command for your situation

- **Full certification** — `setup/certification_lab.yml` prepares the clients,
  cluster and services selected by the profile.
- **Add a CNPE group** — `setup/cnpe_tools.yml` selects its dependencies,
  prepares their clients, checks the running cluster, installs the components
  and initializes access.
- **Reconnect from another computer** — use `setup/hosts/client_access.yml`
  with only the installed components. It also prepares missing clients.
  For Kubernetes access alone use `setup/cluster/fetch-kubeconfig.yml`.

For example, on a Mac or WSL with Homebrew and Ansible, prepare just the
clients while the servers are stopped.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/hosts/controller_tools.yml \
  -e '{"cnpe_components":["tekton","crossplane","argocd","rollouts"]}'
```

Once the servers are ready, run the [resume check](practical-labs.md#resume-after-each-four-hour-stop).
For a cluster that already has these components, refresh access and check the clients.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/hosts/client_access.yml \
  -e '{"certification":"cnpe","certification_addons":["metrics","tekton","crossplane","argocd","rollouts"]}'
kubectl get nodes
kubectl top nodes
helm list -A
tkn pipelinerun list -A
crossplane version
argocd app list --argocd-context pluralsight-kubeadm-argocd
kubectl argo rollouts list rollouts -A
```

An empty list of PipelineRuns, Applications or Rollouts is normal before
creating resources. Crossplane should report both client and server versions.

### Where configuration lives

| Client | Configuration and access |
| --- | --- |
| Kubernetes and clients using its API | Ansible merges the lab context into `~/.kube/config`, selects it and checks `/readyz`. On Pluralsight the context is `pluralsight-kubeadm`. Check `kubectl config current-context`. An exported `KUBECONFIG` must point to the same file. |
| Helm | Uses the Kubernetes context. The [Helm tasks](../setup/tasks/helm_release.yml) use a private inventory-specific kubeconfig, verified chart archives under `artifacts/charts/` and overrides under `artifacts/helm-values/`. No permanent Helm repo alias is required. |
| Argo CD | The lab uses the initial admin Secret to create a TLS-verified session and checks `argocd app list`. The named context is in `$XDG_CONFIG_HOME/argocd/config` or `~/.config/argocd/config`. The public certificate is `artifacts/access/argocd-server.crt`. Automatic login requires the original lab password. After rotation use [argocd login](https://argo-cd.readthedocs.io/en/stable/user-guide/commands/argocd_login/) with your current account. |
| Argo Workflows | `argo` uses Kubernetes access and namespace `argo`. Clear a stale `ARGO_SERVER` override. The browser uses a separate, short-lived token. |
| Dashboards | [Service access](../README.md#service-access) explains `artifacts/access/current.yml` and private `credentials.yml`. Refresh on each controller. Keep secrets and kubeconfigs out of Git. |

### Installation and practice commands

The links in the first column lead to project documentation. The
[client catalog](../setup/vars/controller_clients.yml) selects Homebrew
packages, version checks and Kubernetes API commands. The
[component playbooks](../setup/addons/certification_components.yml) and
[component tasks](../setup/tasks/addons/) own the cluster installations.
Run checks only for installed components.

**Delivery and self-service**

| Project | Installation used by Ansible | Practice from the controller |
| --- | --- | --- |
| [Argo CD](https://argo-cd.readthedocs.io/en/stable/getting_started/) | Pinned upstream install manifest via server-side kubectl apply | `argocd app list` |
| [Argo Workflows](https://argo-workflows.readthedocs.io/en/latest/installation/) | Release manifest, executor identity and UI certificate | `argo list -n argo` |
| [Argo Rollouts](https://argo-rollouts.readthedocs.io/en/stable/installation/) | Release manifest and official kubectl plugin | `kubectl argo rollouts list rollouts -A` |
| [Argo Events](https://argoproj.github.io/argo-events/installation/) | Versioned controller manifest. The exercise creates a temporary EventBus. | `kubectl get eventbus,eventsources,sensors -A` |
| [Flux](https://fluxcd.io/flux/installation/) | Release manifest for a lab without a Git write token. Git bootstrap is a separate workflow. | `flux get sources git -A` |
| [Tekton Pipelines](https://tekton.dev/docs/installation/pipelines/) | Release YAML via kubectl | [tkn](https://github.com/tektoncd/cli) with `tkn pipelinerun list -A` |
| [Crossplane](https://docs.crossplane.io/latest/get-started/install/) | Helm release in `crossplane-system`, then package resources via kubectl | `helm status crossplane -n crossplane-system` and [crossplane version](https://docs.crossplane.io/latest/cli/) |
| [Backstage](https://github.com/backstage/charts) | Helm chart with a lab catalog and template | Browser for the portal. Node 24 and Yarn 4 for [app development](https://backstage.io/docs/getting-started/). Run the project CLI inside a Backstage workspace. |

**Networking and policy**

| Project | Installation used by Ansible | Practice from the controller |
| --- | --- | --- |
| [Istio](https://istio.io/latest/docs/setup/install/istioctl/) | The [master](../setup/addons/istio_install.yml) runs the matching bundled `istioctl install -f` with settings under `/etc/kubernetes/addons/` | `istioctl version` and `istioctl proxy-status` |
| [Bookinfo](https://istio.io/latest/docs/examples/bookinfo/) and [Kiali](https://istio.io/latest/docs/ops/integrations/kiali/) | Istio sample manifests. Kiali is a home lab option with Istio and monitoring. | `kubectl get pods -n bookinfo` and the gateway URL |
| [Linkerd](https://linkerd.io/2-edge/tasks/install-helm/) | Helm CRDs, identity issuer and control plane | `linkerd version` and `linkerd check` |
| [Flagger](https://docs.flagger.app/install/flagger-install-on-kubernetes) | Helm with a selected traffic provider and Prometheus | `kubectl get canaries.flagger.app -A` |
| [Kyverno](https://kyverno.io/docs/installation/installation/) | Helm | `kyverno test .` in a policy test directory and `kubectl get clusterpolicies` |
| [Gatekeeper](https://open-policy-agent.github.io/gatekeeper/website/docs/install/) | Helm | [gator](https://open-policy-agent.github.io/gatekeeper/website/docs/gator/) for offline tests and `kubectl get constrainttemplates` for admission |
| [OPA](https://www.openpolicyagent.org/docs/deploy) | Official OPA image as a cluster-internal server with a mounted lab policy | `opa check .` in a Rego directory and `kubectl get svc -n opa` |
| [Gateway API](https://gateway-api.sigs.k8s.io/guides/) and [Traefik](https://doc.traefik.io/traefik/getting-started/install-traefik/) | Standard CRDs via kubectl, then Traefik via Helm | `kubectl get gatewayclasses` and `helm status traefik -n traefik` |

**Telemetry and costs**

| Project | Installation used by Ansible | Practice from the controller |
| --- | --- | --- |
| [Prometheus, Grafana and Alertmanager](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack) | [Argo CD renders the Helm chart](https://argo-cd.readthedocs.io/en/stable/user-guide/helm/) and owns the Application. It has no Helm release entry. | `argocd app get kube-prometheus-stack`, [promtool](https://prometheus.io/docs/prometheus/latest/command-line/promtool/) for rule files, Grafana and Alertmanager UIs |
| [OpenTelemetry Collector](https://opentelemetry.io/docs/platforms/kubernetes/helm/collector/) | Helm deployment. The [demo](https://opentelemetry.io/docs/demo/kubernetes-deployment/) is a separate chart. | `helm status otel -n opentelemetry` and OTLP from the application |
| [Jaeger](https://www.jaegertracing.io/docs/latest/deployment/kubernetes/) | Helm, with optional local trace storage | `helm status jaeger -n jaeger` and Jaeger UI |
| [OpenCost](https://opencost.io/docs/installation/helm/) | Helm using the existing Prometheus service | `helm status opencost -n opencost` and OpenCost UI |

**Cluster and host tools**

| Project | Installation used by Ansible | Where to practise |
| --- | --- | --- |
| [Kubernetes](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/) | Node packages, containerd, kubeadm init and join | `kubectl get nodes` on the controller. Run kubeadm and inspect kubelet on the nodes. |
| [Calico](https://docs.tigera.io/calico/latest/getting-started/kubernetes/self-managed-onprem/onpremises) | Pinned Calico manifest with the lab pod CIDR | `kubectl -n kube-system get ds calico-node` |
| [Cilium](https://docs.cilium.io/en/stable/installation/k8s-install-helm/) and [Hubble](https://docs.cilium.io/en/stable/observability/hubble/setup/) | Cilium Helm chart with Hubble Relay and UI enabled | `cilium status` and `hubble observe` using the [CCA test's temporary relay connection](../tests/tasks/cca.yml) |
| [Metrics Server](https://github.com/kubernetes-sigs/metrics-server) | Release manifest and kubelet serving certificates | `kubectl top nodes` |
| [Local Path](https://github.com/rancher/local-path-provisioner) and [MetalLB](https://metallb.io/installation/) | Upstream manifests. Optional MetalLB also requires a reserved pool. | `kubectl get storageclasses` and `kubectl get ipaddresspools -A` |
| [AppArmor](https://kubernetes.io/docs/tutorials/security/apparmor/), [Falco](https://falco.org/docs/setup/packages/), [gVisor](https://gvisor.dev/docs/user_guide/install/) and [kube-bench](https://github.com/aquasecurity/kube-bench) | Host packages or runtime bundles. [Audit policy](https://kubernetes.io/docs/tasks/debug/debug-cluster/audit/) is configured on the control plane. | SSH to the relevant guest for host checks. Use `kubectl get runtimeclasses` for gVisor. |
| [Buildah](https://github.com/containers/buildah/blob/main/install.md), [Kustomize](https://kubernetes.io/docs/tasks/manage-kubernetes-objects/kustomization/) and [Crane](https://github.com/google/go-containerregistry/blob/main/cmd/crane/README.md) | Buildah via APT on the first worker for image-building profiles. Homebrew for Kustomize and the optional controller image cache. | Build on the worker. Render manifests and inspect registry images from the controller. |
| [Syft](https://oss.anchore.com/docs/installation/syft/), [Cosign](https://docs.sigstore.dev/cosign/system_config/installation/), [Trivy](https://trivy.dev/) and [KubeLinter](https://github.com/stackrox/kube-linter) | Homebrew with the full CKS and CNPE profiles | [Run local supply-chain checks](../tests/controller_practical.yml) |
| LFCS and LFCA | [Guest packages](../setup/vars/linux.yml) through DNF or APT | [SSH to the selected Linux VM](linux-certifications.md). No Kubernetes context required. |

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
