# Compatibility

## Cluster selection

Choose the profile before bootstrapping. The default is Kubernetes 1.37 with
Calico. The [certification profiles](../profiles/certifications/) override
the minor and CNI for these labs.

| Profile | Kubernetes minor | CNI |
| --- | --- | --- |
| CAPA | 1.36 | Calico |
| CCA | 1.36 | Cilium |
| CNPE and other Kubernetes profiles | 1.37 | Calico |
| LFCS, LFCA | No Kubernetes | None |

For a base cluster without certification add-ons, pass
`-e @profiles/kubernetes-1.36.yml` to select 1.36. Add `-e cni_plugin=cilium`
for Cilium. Bootstrap preserves the installed Kubernetes minor and rejects a
switch between Calico and Cilium. Use a separate cluster or plan a migration
before changing either.

The [CNPE candidate instructions](https://docs.linuxfoundation.org/tc-docs/certification/important-instructions-cnpe)
list Kubernetes 1.37. Check the live instructions before your exam.
For an existing 1.36 practice cluster, keep its minor when resuming. Changing
a profile file does not upgrade the cluster.

## Component versions

[Shared settings](../setup/vars/common.yml) and the
[CNPE catalog](../setup/vars/cnpe_tools.yml) define the releases.
The ranges below describe the playbook checks. Use the upstream references
for vendor support and the exam handbook for exam versions.

| Component | Pinned release | Use in this repository |
| --- | --- | --- |
| Calico | 3.33.0 | 1.35–1.37 |
| Cilium | 1.20.4 | 1.33–1.36; installer stops on 1.37 |
| Argo CD | 3.6.1 | 1.34–1.37 |
| Istio | 1.31.4 | 1.32–1.37. The installer and samples on the master use this release. |
| metrics-server | 0.9.1 | Check kubelet authentication and serving certificates |
| MetalLB | 0.16.2 | Optional native installer; requires a reserved LAN address pool and verifies external HTTP access |
| kube-bench | 0.16.0 | Installation only; select an appropriate CIS benchmark when running it |
| kube-prometheus-stack | 93.1.0 | Argo CD manages Prometheus, Alertmanager and Grafana |
| cert-manager | 1.21.3 | 1.33–1.36 |
| Rancher | 2.15.3 | 1.34–1.36 in the Rancher installer |
| gVisor | 20261102.0 | Full runtime bundle, sidecars and containerd 2.x |
| Falco | 0.45.2 | `modern_ebpf` requires kernel BTF; `kmod` requires matching headers |
| Gitea | 28.3.0 | Guest service, independent of Kubernetes APIs |
| Bash-it | 3.2.0 | Guest shell framework |

### CNPE components

| Tool | Release or chart | Installation |
| --- | --- | --- |
| Flux / Tekton Pipelines | 2.9.5 / 1.20.0 | Pinned manifests |
| Argo Workflows / Rollouts / Events | 4.1.6 / 1.10.2 / 1.9.11 | Pinned manifests |
| Flagger / Linkerd | Charts 1.45.0 / 2026.12.5 | Helm |
| Kyverno | Chart 3.10.0 | Helm and Kyverno CLI 1.20.0 for the exercise |
| Gatekeeper / standalone OPA | Chart 3.24.0 / image 1.23.3 | Helm / Kubernetes resources |
| Local Path Provisioner / Gateway API | 0.0.37 / 1.6.3 | Pinned manifests |
| Traefik / Backstage | Charts 42.3.1 / 2.10.2 | Helm |
| Crossplane | 2.4.3 | Helm and Crossplane CLI 2.5.x for the exercise |
| Jaeger / OpenTelemetry Collector / OpenCost | Charts 4.21.0 / 0.178.2 / 2.5.37 | Helm |

The [OpenTelemetry Demo](../README.md#opentelemetry-demo-on-pluralsight) is
a separate chart. The CNPE `otel` selection installs the Collector.
See the [project installation guides and practice commands](certifications.md#installation-and-practice-commands).

## Controller tools

Run Ansible from WSL or macOS. The optional [development pins](../requirements-dev.txt)
use Python 3.12–3.14, ansible-core 2.21.6 and ansible-lint 26.11.0.
A Homebrew installation can use a different bundled Python version.

| Workflow | Controller requirements |
| --- | --- |
| Base Calico cluster | Ansible, SSH and `kubectl` |
| Full Kubernetes profile, Cilium bootstrap or controller image cache | The [controller tools playbook](../setup/hosts/controller_tools.yml) installs missing Homebrew clients and checks their versions |
| Selective Pluralsight CNPE installation | Ansible, SSH and Homebrew. The selected [exercise clients](certifications.md#controller-clients) are prepared automatically. Crane is included when `controller_image_cache=true`. |
| Linux profiles | Ansible and SSH. The LFCS guest uses AlmaLinux 10.2 with SELinux. LFCA uses Ubuntu 24.04 LTS with AppArmor |

The controller accepts the releases in `tool_versions` and the additional
client versions in `controller_alternate_versions` in [common.yml](../setup/vars/common.yml).
Guest installations use their own pinned versions. For example, the Istio
installer on the master uses the CLI bundled with the selected mesh release.

Keep the [installed kubectl within one minor](https://kubernetes.io/releases/version-skew-policy/#kubectl)
of the API server. A 1.38 client can target 1.37 but exceeds the supported
range for 1.36. Use a 1.37 client when working with both cluster versions.
If your default is 1.38, use a separate shell for CAPA or CCA. With the
versioned Homebrew formula available, these commands leave the global link alone.

```bash
brew install kubernetes-cli@1.35
export PATH="$(brew --prefix kubernetes-cli@1.35)/bin:$PATH"
kubectl version --client
```

Use that shell only for the 1.36 lab. Return to your normal shell for CNPE.
The [client catalog](../setup/vars/controller_clients.yml) uses the executable
on `PATH`. For Tekton and Gator the Homebrew installation path supplies the
package version because their binaries can omit accurate release metadata.
Homebrew installs `promtool` with Prometheus. Ansible does not start the local service.

Backstage development uses Homebrew Node 24, Corepack 0.36.0 or 0.37.0 and
Yarn 4.18.0.

Istio demonstration add-ons are intended for exercises. Installing Jaeger does
not configure an application tracing provider automatically. Configure Istio's
tracing provider before creating tracing policies.

## Upstream references

- [Kubernetes installation requirements](https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/install-kubeadm/)
- [Calico system requirements](https://docs.tigera.io/calico/latest/getting-started/kubernetes/requirements)
- [Cilium Kubernetes compatibility](https://docs.cilium.io/en/stable/network/kubernetes/compatibility/)
- [Argo CD tested Kubernetes versions](https://argo-cd.readthedocs.io/en/stable/operator-manual/tested-kubernetes-versions/)
- [Istio supported releases](https://istio.io/latest/docs/releases/supported-releases/)
- [cert-manager supported releases](https://cert-manager.io/docs/releases/)
- [Rancher 2.15.3 support matrix](https://www.suse.com/suse-rancher/support-matrix/all-supported-versions/rancher-v2-15-3/)
- [Prometheus Helm charts](https://github.com/prometheus-community/helm-charts/tree/main/charts/kube-prometheus-stack)
- [gVisor installation](https://gvisor.dev/docs/user_guide/install/)
- [Falco installation](https://falco.org/docs/setup/)
