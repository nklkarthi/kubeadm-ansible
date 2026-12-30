# Practical certification workflows

Follow the [certification guide](certifications.md) to select a profile. Use the
[GitHub study guides](certifications.md#github-study-guides) for additional
practice. Start with a working lab, change one thing, verify the result and
remove the resources you created.

## Prepare, practise and verify

| Certification | Profile | Detailed exercise material | Automated verification |
| --- | --- | --- | --- |
| LFCS | `profiles/certifications/lfcs.yml` | [Every objective and Linux practice sequence](linux-certifications.md) | `tests/linux.yml`, `tests/tasks/lfcs_practical.yml`, `tests/tasks/lfcs_tools.yml` |
| CKA | `profiles/certifications/cka.yml` | Cluster lifecycle, scheduling, networking, storage and troubleshooting below | `tests/tasks/cka.yml`, `tests/tasks/storage_routes.yml`; HA checks only for a selected multi-control-plane topology |
| CKS | `profiles/certifications/cks.yml` | Runtime confinement, access boundaries, delivery integrity and investigation below | `tests/tasks/cks.yml`, `tests/tasks/kcsa.yml` |
| CNPE | `profiles/certifications/cnpe.yml` | Tenancy, delivery, platform APIs and incident recovery below | `tests/tasks/cnpe.yml` and its component checks |
| CKAD | `profiles/certifications/ckad.yml` | Application build, rollout, configuration, connectivity and debugging below | `tests/tasks/ckad.yml`, `tests/tasks/storage_routes.yml` |

Create only the selected environment using the [README workflow](../README.md#run-a-certification-lab).
For existing Kubernetes VMs, configure and verify one selected profile:

```bash
ansible-playbook -i setup/inventory setup/certification_lab.yml \
  -e @profiles/certifications/ckad.yml
```

Select `cka`, `cks` or `cnpe` for a matching lab. Check the
[cluster minor and CNI](compatibility.md#cluster-selection) before changing
profiles. To preserve a cloud cluster and practise one CNPE group, use
[the selective installer](#cnpe-on-pluralsight).

Full CKS and CNPE profiles include the supply-chain clients. To prepare
those clients separately on the controller, run

```bash
ansible-playbook setup/hosts/supply_chain_tools.yml
```

This verifies the pinned Homebrew versions of Syft, Cosign, Trivy and KubeLinter on
WSL/macOS, installing missing packages. The guests do not need these controller binaries. Vulnerability scans
may download a database; use `artifacts/practice/trivy-cache` for disposable data.

Choose a separate namespace for your work, such as `practice-cka`, `practice-ckad`, `practice-cks`
or `practice-cnpe`. Keep manifests and generated output under the ignored
`artifacts/practice/` directory. Every task should have an observable acceptance
condition; creating a YAML object alone is insufficient.

The Ansible checks create their own temporary namespaces and remove them.
Run them to verify the baseline and read their task files as implementation
references. Your exercise namespaces remain separate so you can inspect and
repair them yourself.
Shared boundary checks use a separate temporary namespace to prove allowed and
denied RBAC requests, cross-namespace isolation, restricted admission, real
NetworkPolicy traffic and quota rejection without changing your exercises.

### Provisioned prerequisites

The table shows what each full profile prepares and which exercises need
an additional playbook.

| Practice prerequisite | Ansible setup | Selected by |
| --- | --- | --- |
| kubectl, Helm and Kustomize | `setup/hosts/controller_tools.yml` | CKA, CKAD, CKS, CNPE |
| Node network/process/TLS/Git diagnosis tools | `setup/hosts/practical_tools.yml` | CKA, CKAD, CKS, CNPE |
| Buildah on the first worker, using its own image storage | `setup/hosts/practical_tools.yml` | CKAD, CKS, CNPE |
| SBOM, signature and manifest scanners on WSL/macOS | `setup/hosts/controller_tools.yml` | CKS, CNPE |
| CNI and native RBAC, admission, Secrets, jobs and scheduling APIs | `setup/kube_cluster.yml` | All Kubernetes profiles |
| Dynamic storage, Ingress and Gateway APIs | `setup/tasks/addons/storage.yml`, `traefik.yml` | CKA, CKAD, CNPE; CKS selects Traefik |
| Node resource metrics for observation and autoscaling | `setup/addons/certification_addons.yml` | CKA, CKAD, CNPE |
| AppArmor, gVisor, Falco, CIS tools and audit logging | `setup/security/`, `setup/tasks/addons/audit.yml` | CKS; CNPE also selects audit logging |
| GitOps, workflows, progressive delivery, telemetry, policy, mesh and platform APIs | `setup/kubernetes_certification.yml`, selected `setup/tasks/addons/` | CNPE |
| Linux administration, storage, directory, networking and virtualization tools | `setup/hosts/linux_foundation.yml`, `setup/vars/linux.yml` | LFCS |
| LAN LoadBalancer controller and pool | `setup/addons/loadbalancer.yml` | Explicit exercise selection with reserved addresses |
| Additional HA control planes and proxy | `setup/hosts/ha_lab.yml`, `setup/ha_certification.yml` | Explicit CKA HA selection |
| Operator installation and custom platform APIs | `setup/tasks/addons/crossplane.yml` through `setup/addons/certification_stack.yml` | CNPE; explicit CKA operator exercise |

The image build check is in `tests/tasks/image_build.yml`. The supply-chain
checks run in both CKS and CNPE and can also run without VMs:

```bash
ansible-playbook tests/controller_practical.yml
```

## CKA

CKA is a hands-on, performance-based exam. The
[official CKA objectives](https://training.linuxfoundation.org/certification/certified-kubernetes-administrator-cka/)
cover cluster architecture/installation/configuration 25%, workloads/scheduling
15%, services/networking 20%, storage 10%, and troubleshooting 30%.
Use the CKA profile for a base cluster with metrics, dynamic storage and routing.

### 1. Build and maintain the cluster

**Task:** inspect the kubeadm configuration, container runtime, CNI and node
versions. Explain how a worker joins and how the control plane authenticates it.
Create a namespace-scoped Role and binding, then prove its ServiceAccount can
perform the intended action and cannot administer another namespace. Render
Helm/Kustomize resources. For the operator-installation objective, the existing
Crossplane installer provides a pinned operator and composition function:

```bash
ansible-playbook -i setup/inventory setup/addons/certification_stack.yml \
  -e '{"certification_addons":["crossplane"]}'
```

Inspect its CRDs, function health and reconciliation conditions. This is an
explicit exercise selection, like the optional LoadBalancer and HA labs;
the ordinary CKA profile keeps those additional components out of its baseline.
Use a fresh certification run afterwards to return to the profile's original
component selection and remove the exercise's additional controllers and APIs.

**Verify:** all expected nodes are Ready, system workloads are healthy, the
selected context reaches the API, and both RBAC requests produce the expected
result. **Failure drill:** remove a practice binding, diagnose the forbidden
request, restore the narrow permission and repeat it. **Cleanup:** delete the
practice namespace and only the cluster-scoped objects you created.

### 2. Maintain workloads and scheduling

**Task:** perform a rolling update and rollback; consume ConfigMaps/Secrets;
configure requests, limits, probes, affinity and tolerations. Scale an application
with an HPA using the metrics API. Drain one worker, inspect replacement pods,
then uncordon it.

**Verify:** application responses remain correct, new pods satisfy placement,
and HPA reports usable metrics. **Failure drill:** use an unsatisfiable node
selector or oversized request, explain Pending events and correct it. Remove
practice labels/taints and uncordon the worker when finished.

### 3. Route traffic and isolate workloads

**Task:** compare ClusterIP, NodePort and a supported LoadBalancer implementation;
configure Ingress and Gateway API routes; resolve Service names through CoreDNS.
Add namespace-scoped default-deny policy and explicit application/DNS allowances.

**Verify:** inspect EndpointSlices and route conditions, then make real requests
from allowed and denied clients. **Failure drill:** break a Service target port,
then a route backend reference; use events and endpoint evidence to distinguish
them from a DNS or policy failure. Restore each declaration before moving on.
LoadBalancer exposure requires a provider/controller; pending external addresses
alone do not prove application failure.

For local LAN LoadBalancer practice, reserve unused addresses outside DHCP and
declare them in an ignored file such as `artifacts/practice/metallb.yml` under
`metallb_addresses` (a YAML list of address ranges or CIDRs). Install the controller:

```bash
ansible-playbook -i setup/inventory setup/addons/loadbalancer.yml \
  -e @artifacts/practice/metallb.yml
```

The installer has no guessed address pool and leaves automatic assignment off.
It runs `tests/loadbalancer.yml` to verify allocation and HTTP traffic from the
controller, then removes that test's namespace and Service.
Annotate only the exercise Service with
`metallb.io/address-pool: practice` and use `type: LoadBalancer`. Verify its
allocated address with a real request from WSL. Remove the exercise Service
before removing its pool. On Pluralsight, use the [published HTTP routes](#open-the-selected-services)
for the routing exercise.

### 4. Provision and recover storage

**Task:** compare static PVs with dynamic claims, access modes and reclaim
policies. Write a unique marker, replace the consumer and verify persistence.
Use a disposable claim for deletion/reclaim experiments.

**Failure drill:** select an unavailable StorageClass or mismatched access mode,
diagnose claim events and correct the request. **Cleanup:** remove consumers
before their claims and verify the intended reclaim behaviour.

### 5. Troubleshoot and rehearse recovery

**Task:** diagnose a failed workload through events, current/previous logs,
resource metrics and runtime/node logs. On a disposable worker, stop kubelet,
identify the resulting node condition, restart it and verify recovery. Rehearse
a version-compatible kubeadm upgrade one node at a time using the matching
Kubernetes upgrade instructions and the profile's release pins.

**Verify:** save and validate an authenticated etcd snapshot, then restore it
into an isolated directory. The automated CKA check does that isolated restore;
it does not replace the live database or prove full disaster recovery. Practise
replacing live data only in a deliberately disposable environment. Remove the
test snapshot/restore directory and confirm node and application health.

### Optional high availability topology

Use the [optional CKA HA lab](certifications.md#optional-cka-high-availability-lab)
for quorum and API failover checks. The default topology has one control plane.

## CKAD

The [official CKAD objectives](https://training.linuxfoundation.org/certification/certified-kubernetes-application-developer-ckad/)
weight build/design 20%, deployment 20%, observation/debugging 15%,
environment/security 25%, and networking 20%.

### 1. Build and deliver an application

**Goal:** create a small HTTP image, run two replicas and serve a unique response.
The CKAD profile installs Buildah on the first worker. Connect using the
[home lab key](../README.md#home-lab) or the Pluralsight `cloud_user` account.
Create a build directory and a Dockerfile based on
`busybox:1.37.0` which places a marker in `/www/index.html` and runs
`httpd -f -p 8080 -h /www`.

**Build and export, on the worker:** use the exact image name in both commands.
Buildah uses a separate storage driver and does not reconfigure containerd.

```bash
sudo buildah --storage-driver vfs bud --isolation chroot --network host \
  -t docker.io/library/ckad-web:lab /var/tmp/ckad-build
sudo buildah --storage-driver vfs push docker.io/library/ckad-web:lab \
  docker-archive:/var/tmp/ckad-web.tar:docker.io/library/ckad-web:lab
```

On the controller, choose the inventory for this exercise. Use
`inventory=inventories/pluralsight.ini` for cloud servers. Fetch the archive
from the first worker, import it into containerd on every node and remove
the temporary copies.

```bash
inventory=setup/inventory
ansible -i "$inventory" 'worker_nodes[0]' -b -m ansible.builtin.fetch \
  -a 'src=/var/tmp/ckad-web.tar dest=artifacts/practice/ckad-web.tar flat=true'
ansible -i "$inventory" cluster_nodes -b -m ansible.builtin.copy \
  -a 'src=artifacts/practice/ckad-web.tar dest=/tmp/ckad-web.tar mode=0600'
ansible -i "$inventory" cluster_nodes -b -m ansible.builtin.command \
  -a 'ctr --namespace k8s.io images import /tmp/ckad-web.tar'
ansible -i "$inventory" cluster_nodes -b -m ansible.builtin.file \
  -a 'path=/tmp/ckad-web.tar state=absent'
```

Use the imported image's exact name and `imagePullPolicy: Never` for that local
exercise. Alternatively, use your own registry and a digest-pinned image.
**Verify:** run two replicas with resource limits and request the HTTP marker
through their Service. The automated image check also builds, exports, imports
and executes an image, then removes its unique image and temporary archives.

**Failure drill:** select an unavailable tag, inspect pod events and correct
the image reference. **Cleanup:** delete only the exercise namespace and remove
the temporary image when no practice workload uses it.

### 2. Configure and secure a multi-container workload

**Task:** an init container writes a file to `emptyDir`; an application reads it
and consumes a ConfigMap and Secret. Add a companion container that reads the
same file. Run as a non-root UID, disable automatic service-account token mounts,
drop capabilities, and specify resource requests and limits.

**Verify:** inspect each container's logs; use `kubectl exec` to check the shared
file and effective UID. Check that the expected configuration is consumed without
printing secret values into retained logs.

**Failure drill:** use the wrong Secret key or make the init container exit with
an error. Explain the difference between configuration errors and init failures,
repair the workload, and verify completion/readiness. **Cleanup:** delete the
namespace, including its ConfigMaps and Secrets.

### 3. Control a rollout and repair health checks

**Task:** deploy two replicas with startup, readiness and liveness probes. Change
the application response through a rolling update; examine its history and
perform an undo. Repeat a traffic switch with separate blue and green Deployments.
Render a Helm chart and a Kustomize overlay, then compare their resulting objects.

```bash
kubectl -n practice-ckad rollout status deployment/web --timeout=180s
kubectl -n practice-ckad rollout history deployment/web
kubectl -n practice-ckad get pods,events
kubectl -n practice-ckad logs deployment/web --all-containers
```

**Verify:** make requests through the Service and observe the expected revision;
inspect ready EndpointSlices, not only Deployment status. **Failure drill:**
give readiness the wrong port, diagnose the empty ready-backend set, and repair it.
**Cleanup:** remove releases and the exercise namespace.

### 4. Make application data survive replacement

**Task:** request a PVC from `local-path`, mount it into a workload, write a unique
marker, then replace the pod. Compare that result with `emptyDir`.
**Verify:** the new pod reads the same marker; inspect PVC, PV, StorageClass and
pod events. **Failure drill:** select a nonexistent StorageClass, diagnose the
Pending claim, and correct it. **Cleanup:** remove consumers before deleting the
PVC; verify that the disposable PV is reclaimed.

### 5. Diagnose service and network-policy failures

**Task:** expose the application with a Service and an Ingress. Add default-deny
policy, then permit only a labelled client and the DNS traffic it needs.
**Verify:** an allowed client reaches HTTP, an unlabelled client cannot, and
name resolution works. Inspect selectors, target ports and EndpointSlices.
**Failure drill:** change the Service selector and distinguish that failure from
policy denial. Restore it and repeat both positive and negative requests.
**Cleanup:** delete only the exercise namespace and its routes.

### 6. Extend and troubleshoot the application environment

Practise Jobs/CronJobs, quotas/LimitRanges, ServiceAccounts/RBAC, and discovering
an installed CRD such as the routing APIs. Submit an over-quota request and prove
admission rejects it; correct the request and verify scheduling. Compare
`kubectl api-resources` with `kubectl explain`; replace a deprecated API in a
local manifest before applying it. Finish by recreating one task from a blank file.

## CKS

The [official CKS curriculum](https://training.linuxfoundation.org/certification/certified-kubernetes-security-specialist/)
allocates 15% to cluster setup, 15% to cluster hardening, 10% to host hardening,
20% to workload protections, 20% to supply-chain security and 20% to runtime investigation.

| Drill | Required action | Acceptance condition | Failure and recovery |
| --- | --- | --- | --- |
| Network and API boundaries | Restrict an exercise namespace and test an unprivileged ServiceAccount | Allowed request succeeds; prohibited namespace/resource access fails | Remove an allow rule, identify the missing permission, restore only that rule |
| TLS ingress and binary integrity | Create a SAN-bearing test certificate and TLS Secret, bind an Ingress to it, and verify a published binary digest | HTTPS verifies with the intended CA and hostname; correct digest verifies | Break the Secret/reference or alter a binary copy, then restore the declared input |
| Node endpoint exposure | Inspect listening ports and access to node/metadata endpoints | Only intended paths are reachable from the test workload | Identify and repair an unnecessarily exposed endpoint in the disposable lab |
| Baseline assessment | Run `kube-bench` on the selected node and inspect one finding | Explain evidence, remediation and impact | Apply a narrow correction, rerun that assessment and retain other settings |
| Accounts and upgrades | Minimize ServiceAccount permissions and rehearse a compatible patch upgrade | A limited account cannot perform an administrative action; nodes recover after the upgrade | Diagnose excessive RBAC or a package/version mismatch and restore the declared baseline |
| Kernel confinement | Compare RuntimeDefault seccomp/AppArmor and a gVisor RuntimeClass | Inspect actual process confinement and sandbox kernel output | Use an invalid runtime/profile, inspect events, restore the working selection |
| Workload isolation | Enforce restricted admission, disable privilege escalation and use read-only roots | An unsafe pod is rejected; a compliant workload runs | Supply a writable `emptyDir` for an application that legitimately needs temporary files |
| Secrets and tenants | Scope secret access and isolate namespaces | A different tenant cannot read or mount the secret | Correct an overbroad RoleBinding and repeat both tests |
| Encrypted workload traffic | Configure strict Istio mutual TLS between injected workloads | Meshed clients succeed; an incompatible unmeshed client is rejected | Inspect injection and policy before changing transport security |
| Delivery integrity | Use the prepared Buildah client to compare image footprints; produce an SBOM, inspect an image and validate a signature | Identify dependencies; verify the approved artifact; reject tampering | Correct the artifact/reference rather than bypassing verification |
| Registry admission | Use the native ValidatingAdmissionPolicy API to scope an allowed-registry rule to the practice namespace | An unapproved image reference is rejected and an allowed one is accepted | Correct the image/rule; remove its binding and policy after the drill |
| Static analysis | Run KubeLinter and Trivy against a deliberately unsafe exercise manifest | Required findings disappear after correcting the workload | Remove privilege, pin the image and define appropriate limits |
| Runtime investigation | Generate a uniquely named write in a disposable container | Falco records that exact activity on the actual workload node | Map pod → node → runtime evidence; remove only the test file/workload |
| Audit trail | Make a labelled API request and locate its audit event | Actor, verb and resource are identifiable without secret bodies | Fix the narrow policy or log path and repeat the request |

The CKS profile prepares audit logging, AppArmor, gVisor, Falco and kube-bench.
The automated runtime checks are in `tests/tasks/cks.yml`; the shared negative
RBAC, admission and network cases are in `tests/tasks/kcsa.yml`. Do not change
the real controller's SSH/firewall while practising host hardening: use the lab node.

### Supply-chain exercise without publishing an artifact

Use the [worker image exercise](#1-build-and-deliver-an-application) to
create `artifacts/practice/ckad-web.tar`. The CKS profile also installs Buildah.
Save your practice Kubernetes manifests in `artifacts/practice/manifests/`
before running the scanners.

```bash
umask 077
mkdir -p artifacts/practice
syft docker-archive:artifacts/practice/ckad-web.tar -o cyclonedx-json \
  > artifacts/practice/sbom.json
kube-linter lint artifacts/practice/manifests
TRIVY_CACHE_DIR="$PWD/artifacts/practice/trivy-cache" \
  trivy config --skip-check-update artifacts/practice/manifests
```

Inspect findings, repair the manifest and rerun. For image vulnerabilities,
use `trivy image` against the selected image and its downloaded database;
configuration scanning alone is not a vulnerability scan.

For a local Cosign 3 signing exercise, create disposable test keys and an explicit
local-only signing configuration. This exercise deliberately uses no public
transparency service; its verification checks the local public key and artifact.

```bash
COSIGN_PASSWORD='' cosign generate-key-pair --output-key-prefix artifacts/practice/lab-key
cosign signing-config create --no-default-fulcio --no-default-oidc \
  --no-default-rekor --no-default-tsa --out artifacts/practice/local-signing.json
COSIGN_PASSWORD='' cosign sign-blob --key artifacts/practice/lab-key.key \
  --signing-config artifacts/practice/local-signing.json \
  --bundle artifacts/practice/sbom.bundle.json artifacts/practice/sbom.json
cosign verify-blob --key artifacts/practice/lab-key.pub \
  --bundle artifacts/practice/sbom.bundle.json --insecure-ignore-tlog \
  artifacts/practice/sbom.json
```

Copy the SBOM, alter the copy and verify that the same bundle rejects it.
Remove the disposable key, bundle and exercise output afterwards. Public image
signing and admission verification are separate exercises using your own registry
and its chosen trust policy. Never commit private keys or registry credentials.

## CNPE

The [official CNPE objectives](https://training.linuxfoundation.org/certification/certified-cloud-native-platform-engineer-cnpe/)
weight architecture 15%, GitOps/delivery 25%, self-service APIs 25%, operations 20%,
and security/governance 15%. Use the [Pluralsight workflow](#cnpe-on-pluralsight)
to install the tools for each exercise and open the selected web interfaces.

### CNPE readiness test

The [exam instructions](https://docs.linuxfoundation.org/tc-docs/certification/important-instructions-cnpe)
describe 15–20 practical tasks in two hours. The [official FAQ](https://docs.linuxfoundation.org/tc-docs/certification/frequently-asked-questions-cnpe)
sets the pass mark at 64%. The following 18 original exercises follow the
[official competencies](https://github.com/cncf/curriculum/tree/main/cnpe).
Their individual points, timing and readiness targets are practice choices.

**Prepare the lab.** Start with [Tekton and Crossplane](#practise-a-scanned-self-service-release).
For the other rows use the linked tool groups below. On a small cluster,
prepare one group at a time and keep a cumulative timer. Allow time for
installation and cleanup outside the timer. Use the playbook tests to
check prerequisites before practice. Their temporary objects disappear
after each run. Create your own namespace, workload and uniquely named
cluster resources for the exercise.

**Simulate the exam.** Use the assigned host, context and namespace for
each task. On the exam, SSH from `base` to the specified host and `exit`
back to `base` before switching hosts. Practise with `kubectl explain`,
`kubectl auth can-i`, `kubectl get events`, `yq` and `curl`. The Pluralsight
examples run on your controller with the `pluralsight-kubeadm` context.
Follow the
[permitted resources](https://docs.linuxfoundation.org/tc-docs/certification/certification-resources-allowed)
and use the terminal, installed help and task references. Close solutions,
personal notes and the Ansible test code. Reserve 10 minutes for review.
If stuck after a few minutes, mark the task and return to it.

| # | Task | Evidence for full credit | Points |
| --- | --- | --- | ---: |
| **Architecture** | **15 minutes** | [Storage and routing](#test-storage-routing-and-self-service) and [costs](#test-observability-and-costs) | **15** |
| 1 | Expose a two-replica service, configure requests and mount persistent storage on a separate single-writer workload. | HTTP succeeds. A marker survives replacement of the writer pod. | 5 |
| 2 | Measure CPU, memory and cost for a namespace. Adjust an oversized request and repeat with the same load. | Compare equal time windows and show a lower allocation without lost responses or pending pods. | 5 |
| 3 | Give two tenants independent quotas, LimitRanges and scoped roles. | An oversized request fails in one tenant. The other can deploy and cannot read its neighbour's Secrets. | 5 |
| **GitOps and delivery** | **27 minutes** | [Git reconciliation](#practise-gitops-recovery-on-pluralsight), [CI](#run-the-ci-exercises-one-at-a-time) and [rollouts](#test-argo-rollouts-independently) | **25** |
| 4 | Deliver an application and a supporting resource from a versioned source. Introduce drift and then a bad revision in a practice repository. | Show the controller correcting live drift, then restore a working Git revision and verify the endpoint. | 8 |
| 5 | Create a two-task pipeline. Pass a result to the deploy task and handle a missing input. | The expected value reaches the consumer. A failed prerequisite stops deployment. | 8 |
| 6 | Promote a blue-green revision and reject a faulty candidate. Repeat with [Flagger](#test-flagger-with-istio-and-prometheus) for a metrics-driven canary. | Compare stable and preview traffic and confirm recovery after abort. | 9 |
| **Platform APIs** | **28 minutes** | [Self-service release](#practise-a-scanned-self-service-release) | **25** |
| 7 | Define a namespaced platform API with a required non-empty string and a selectable configuration. | A valid object is accepted. An invalid one fails on the intended field. | 6 |
| 8 | Give a workflow identity permission to submit a request. Forward the requested value to a consumer. | The consumer prints the supplied value and the identity has no access in another namespace. | 7 |
| 9 | Bind a composition, change the request and inspect conditions. | The operator reconciles the new value without a direct edit to the generated object. | 6 |
| 10 | Package the request as a reusable parameterised workflow or template. Invoke it twice with different names. | Both requests produce independent outputs. Removing one leaves the other intact. | 6 |
| **Operations** | **23 minutes** | [Monitoring and tracing](#test-observability-and-costs) | **20** |
| 11 | Instrument a request, graph an application metric, fire a test alert and locate a related log and trace. | Identify a common service or request ID, show a non-empty Grafana query and confirm Alertmanager received the alert. | 7 |
| 12 | Measure release frequency, change failure rate and recovery time using a release history. | State the window, denominator and units, then identify one bottleneck and measure the change after a fix. | 6 |
| 13 | Break a practice ServiceMonitor selector or an application export endpoint. | Identify the first missing signal, fix the declaration and show a fresh sample or trace after recovery. | 7 |
| **Security** | **17 minutes** | [Mesh](#test-service-mesh-policies), [policies](#test-governance-policies) and [supply chain](#supply-chain-exercise-without-publishing-an-artifact) | **15** |
| 14 | Require encrypted, authenticated service calls and restrict an HTTP path. | A trusted caller succeeds. An unmeshed or unauthorised caller fails for the expected reason. | 3 |
| 15 | Restrict a pipeline account to its namespace and required resources. | Demonstrate an allowed action and a denied Secret read using impersonation. | 3 |
| 16 | Generate an SBOM and trace a labelled deployment to its identity and policy decision. | Match the artifact digest, component, API actor and evidence without printing credentials. | 3 |
| 17 | Apply a mutation and validation policy in an isolated namespace. | Compare the admitted object, a rejected object and the relevant policy output. | 3 |
| 18 | Block a release on a manifest scanner finding, then correct only the failing field. | The bad run leaves no request or consumer. The corrected run provisions and executes the workload. | 3 |

**Score your own work.** Award each row's points only when you can show
the evidence without copying the solution. Target at least **85/100 twice**,
at least 70% in each domain and 10 minutes left for review. For the second
attempt, change the namespace, inputs and failure mode. Repeat weak rows
from a blank namespace. A split session measures skills. Practise a continuous
two-hour session on a prepared lab to check pacing.

For task 12, try a 24-hour window with eight deployments. Two needed rollback.
The first failed at 09:00 and recovered at 09:12. The second failed at 14:20
and recovered at 14:48. Check your calculations against eight deployments
per day, a 25% change failure rate and a mean recovery time of 20 minutes.
If a new check prevents the second failed deployment and a corrected one
succeeds instead, compare the new failure rate and mean recovery time.

Use a dedicated practice repository for Git changes. Delete only your own
exercise namespace and uniquely named cluster objects when finished.
Keep the same cluster between four-hour sessions.

The [full CNPE profile](../profiles/certifications/cnpe.yml) includes the
supply-chain clients, Buildah on the first worker and API audit logging.
The selective cloud installer manages add-ons and controller clients. To configure the audit
policy separately on the home cluster, run

```bash
ansible-playbook -i setup/inventory setup/addons/certification_stack.yml \
  -e '{"certification_addons":["audit"]}'
```

This reconciles the audit settings and waits for the API server; it does not
rebuild VMs. The standard Backstage template records a request with `debug:log`;
it does not provision a Crossplane object automatically. Connecting those
systems is a development exercise, with Node/Corepack/Yarn prepared by the profile.

`tests/tasks/cnpe.yml` combines working delivery, storage/routing, monitoring,
workflow, rollout, telemetry, policy, Crossplane, Backstage and Istio checks.
Run the full environment checks after a scenario, then delete only your practice
namespace and any uniquely named cluster-scoped API/policy objects you created.

### CNPE on Pluralsight

Use [the cloud inventory](../inventories/pluralsight.ini) from WSL or macOS.
Set up [SSH and sudo access](../README.md#pluralsight-lab) before starting.
Keep credentials out of the inventory and command history.

| Starting point | Next action |
| --- | --- |
| Empty or replacement servers | [Bootstrap Kubernetes](#set-up-the-cluster-once), then [install Metrics Server](#enable-kubectl-top-after-a-fresh-bootstrap) |
| Same servers after a stop | [Resume and check the cluster](#resume-after-each-four-hour-stop) |
| Existing cluster on a new controller | [Fetch kubeconfig](#fetch-credentials-for-an-existing-cluster) |
| Continue from a Mac | [Connect to the same lab from macOS](#connect-to-the-same-lab-from-macos) |
| Ready cluster | [Select a tool group](#install-the-tools-for-each-exercise) and [open its services](#open-the-selected-services) |
| Disposable cluster to rebuild | [Reset the cluster](#reset-an-existing-cloud-lab-when-you-need-a-clean-cluster) |

#### Resume after each four-hour stop

In the Pluralsight Cloud Servers dashboard, select **Start Server** on the same
master and both workers. Start all three close together because each server has
its own four-hour timer. Wait for them to become ready. Keep the DNS names in
the inventory and kubeconfig as the public IPv4 addresses change.
[Pluralsight Cloud Servers lifecycle](https://help.pluralsight.com/hc/en-us/articles/24393014172052-Cloud-servers#cloud-server-timeout-and-expiration)

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cluster/resume_cluster.yml
```

The playbook connects to both workers and the master over SSH using their
[trusted host keys](../README.md#pluralsight-ssh-host-keys). It checks API
readiness and waits for the nodes, networking and DNS. Check that the output
lists all three nodes and that your PVCs are `Bound`. Applications can take
another few minutes to finish starting. Reuse the same dashboard URLs. If a
stop interrupted installation, rerun that group's install command once the
cluster is ready.

The resume check uses a private kubeconfig under `artifacts/`. Use
[fetch-kubeconfig](#fetch-credentials-for-an-existing-cluster) to refresh the
context in `~/.kube/config` when needed.

With the default `cnpe_persist_data=true`, Prometheus, Grafana, Alertmanager,
Jaeger and Backstage use local volumes. Preserve the PVCs and the nodes that
hold them. Pluralsight deletes servers after 14 days without a start. Check
the expiration date in the [Cloud Servers dashboard](https://help.pluralsight.com/hc/en-us/articles/24393014172052-Cloud-servers#cloud-server-timeout-and-expiration).

#### Set up the cluster once

From the repository root, install missing tools on the controller. Keep
[`kubectl` within one minor of the API server](https://kubernetes.io/releases/version-skew-policy/#kubectl).

```bash
brew install ansible kubernetes-cli helm
```

Pluralsight nodes pull container images directly. If a node cannot reach a registry,
install `crane` on the controller and add `-e controller_image_cache=true` to the
selected tool installation. Chart and manifest downloads still use the controller.

On **empty servers**, check SSH to all three hosts and bootstrap Kubernetes
1.37, the version selected by the CNPE profile. Bootstrap installs the
`pluralsight-kubeadm` context. Verify API readiness and check that all three
nodes are `Ready` before installing the first tool group.

```bash
ansible -i inventories/pluralsight.ini cloud_servers -m ansible.builtin.ping
ansible-playbook -i inventories/pluralsight.ini setup/kube_cluster.yml \
  -e k8s_version=v1.37 -e download_via_controller=true
kubectl --context pluralsight-kubeadm --request-timeout=10s get --raw=/readyz
kubectl --context pluralsight-kubeadm --request-timeout=15s get nodes
```

#### Enable `kubectl top` after a fresh bootstrap

The base cluster leaves Metrics Server out. To see CPU and memory usage,
install it once after bootstrap or a reset. A normal four-hour stop keeps it
installed. Selecting another tool such as Tekton does not install it.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml \
  -e '{"cnpe_components":["metrics"]}'
kubectl --context pluralsight-kubeadm top nodes
kubectl --context pluralsight-kubeadm top pods -A
```

Check that all three nodes report CPU and memory. If the first samples are
still pending, wait a minute and repeat the two `kubectl` commands.

#### Reset an existing cloud lab when you need a clean cluster

**This discards Kubernetes state on all three hosts.** Save any practice data
you need. A reset leaves the VMs in place and can leave local storage files
on their disks. The minor-switch flag allows removal of Kubernetes packages
when their installed minor differs from the target.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/maintenance/kube_reset.yml \
  -e k8s_version=v1.37 -e reset_allow_minor_switch=true
```

After reset, repeat [bootstrap](#set-up-the-cluster-once), install Metrics
Server if needed and select your next tool group.

#### Fetch credentials for an existing cluster

Run this once on each controller that needs the cluster context. It updates
`~/.kube/config` and verifies access to the nodes.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cluster/fetch-kubeconfig.yml
```

#### Connect to the same lab from macOS

Start the same three servers if they have stopped. In the Mac checkout on
`main`, run `git pull --ff-only`. Check that Homebrew is on your `PATH`.
For Kubernetes access alone you need `ansible` and `kubernetes-cli`.
The [client access playbook](certifications.md#choose-the-command-for-your-situation)
prepares the clients for the tools you already installed.

Verify the [SSH host keys](../README.md#pluralsight-ssh-host-keys) on the Mac.
Use the [Pluralsight credentials](../README.md#pluralsight-lab) in this shell.
If you use the same password for SSH and sudo, enter it once in zsh.

```bash
printf 'Pluralsight password: '
IFS= read -rs ANSIBLE_PASS
echo
export ANSIBLE_PASS
export ANSIBLE_BECOME_PASS="$ANSIBLE_PASS"
```

Run the [resume check](#resume-after-each-four-hour-stop) and then
[fetch kubeconfig](#fetch-credentials-for-an-existing-cluster) on the Mac.
Keep kubeconfigs, private keys and `artifacts/` local to each controller.
Switching computers requires no cluster reset or installation.

```bash
kubectl --context pluralsight-kubeadm get nodes
kubectl --context pluralsight-kubeadm top nodes
```

For Argo CD, [refresh the CLI login](#practise-gitops-recovery-on-pluralsight)
on the Mac. If its public IP differs, first refresh the
[dashboard firewall rule](#open-the-selected-services) from that network.
The rule permits one controller public IP at a time. Run
`unset ANSIBLE_PASS ANSIBLE_BECOME_PASS` when finished.

#### Check an existing cluster that stops responding

If the error says `no such host`, first check the lab server state and DNS.
Compare the name from your usual resolver with a public DNS answer. For example,
use `nslookup 737f3fac481c.mylabserver.com` and
`nslookup 737f3fac481c.mylabserver.com 1.1.1.1` where available.
A stale negative response can persist after a restart. Retry the resume command
when the normal lookup succeeds. Keep the DNS name and CA in kubeconfig.

Check SSH first, then test the API on the master and from your controller.

```bash
ansible -i inventories/pluralsight.ini cloud_servers -m ansible.builtin.ping
ansible -i inventories/pluralsight.ini kubeadm-master --become \
  -m ansible.builtin.command \
  -a 'kubectl --kubeconfig=/etc/kubernetes/admin.conf --request-timeout=10s get --raw=/readyz'
kubectl --context pluralsight-kubeadm --request-timeout=10s get --raw=/readyz
```

If SSH fails, check the server status and [host keys](../README.md#pluralsight-ssh-host-keys).
If the master's local API check fails, inspect the control plane before
adding tools. If only the controller check fails, verify DNS and TCP port
6443. Fetch kubeconfig again if the cluster was replaced.

#### Install the tools for each exercise

[cnpe_tools.yml](../setup/cnpe_tools.yml) adds or tunes tools on the existing
cluster. Install one tool or exercise group at a time after the API health
check passes. Earlier groups stay installed when you select a new one.
For a clean lab on small hosts, [reset and bootstrap](#reset-an-existing-cloud-lab-when-you-need-a-clean-cluster)
between groups. Keep the cluster intact between dependent tools in a group.
Running the playbook without `cnpe_components` selects Metrics Server.

For example, install Tekton on the existing cluster.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml \
  -e '{"cnpe_components":["tekton"]}'
```

The installer resolves dependencies, prepares [matching clients](certifications.md#controller-clients)
and verifies access after installation. Use the linked exercises in order
within a group. Run its test after each install.

| Group | Install sequence | What to verify |
| --- | --- | --- |
| [GitOps](#practise-gitops-recovery-on-pluralsight) | Argo CD → Flux | Restore deleted or changed resources from Git |
| [CI and workflows](#run-the-ci-exercises-one-at-a-time) | Tekton → Workflows → Events | Pass task results, run a DAG and trigger a Job |
| [Scanned self-service release](#practise-a-scanned-self-service-release) | Tekton → Crossplane | Block a noncompliant release and reconcile a corrected request |
| [Progressive delivery](#test-argo-rollouts-independently) | Rollouts, then [Flagger with Istio](#test-flagger-with-istio-and-prometheus) | Promote a healthy release and recover from a failing one |
| [Governance](#test-governance-policies) | Kyverno → Gatekeeper → OPA | Compare admission decisions and a standalone policy API |
| [Self-service](#test-storage-routing-and-self-service) | Storage → Traefik → Backstage → Crossplane | Reclaim a volume, route HTTP, run a template and compose a resource |
| [Observability and costs](#test-observability-and-costs) | Monitoring → Jaeger → Collector → OpenCost | Follow a trace, query metrics, receive an alert and inspect allocations |
| [Service mesh](#test-service-mesh-policies) | Istio → Bookinfo → Linkerd | Check traffic routing and authenticated requests |

For the exam tool list, see the [CNPE instructions](https://docs.linuxfoundation.org/tc-docs/certification/important-instructions-cnpe#cnpe-exam-tools).
Use the [full profile](#cnpe) for the host and supply-chain exercises.

#### Tune a tool without rebuilding

Save only the settings you want to override in a local variables file.
For example, save this as `artifacts/practice/cnpe-settings.yml` after
installing monitoring. The outer `opencost` selects the release and the inner
key belongs to the chart.

```yaml
cnpe_components: [opencost]
certification_helm_values:
  opencost:
    opencost:
      exporter:
        resources:
          limits:
            memory: 768Mi
```

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml \
  -e @artifacts/practice/cnpe-settings.yml
```

Pass the file again when reconciling the same tool. The monitoring release
key is `kube-prometheus-stack`. For manifest overrides, use
`certification_manifest_patches` with a versioned name such as
`tekton-v1.20.0`. Use `mesh_profile` for Istio and `cnpe_opa_policy` for OPA.
Setting `cnpe_persist_data: false` uses ephemeral storage. Changing storage
modes can replace the application's data store.

#### Practise GitOps recovery on Pluralsight

Install and check one controller at a time on the running cluster. If the
controller is already installed, run just its `tests/gitops.yml` command.
Each test uses the pinned Podinfo release in a temporary namespace and
removes the exercise resources afterward.

**Argo CD** renders the Helm chart. The test scales the deployment down to
zero and waits for automatic sync to restore the replica.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["argocd"]}'
ansible-playbook -i inventories/pluralsight.ini tests/gitops.yml -e gitops_tool=argocd
```

The test uses Kubernetes credentials. Installation also initializes the Argo CD CLI.
To refresh the login on another controller while the server still has the
initial admin Secret, run

```bash
ansible-playbook -i inventories/pluralsight.ini setup/hosts/client_access.yml \
  -e '{"certification":"cnpe","certification_addons":["argocd"]}'
argocd app list --argocd-context pluralsight-kubeadm-argocd
```

**Flux** applies the Kustomize directory. The test compares the fetched and
applied revisions, deletes the test Service and waits for Flux to recreate it
with a ready backend.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["flux"]}'
ansible-playbook -i inventories/pluralsight.ini tests/gitops.yml -e gitops_tool=flux
```

To observe reconciliation, run `kubectl get applications.argoproj.io -n argocd -w`
or `kubectl get kustomizations.kustomize.toolkit.fluxcd.io -A -w` in another
terminal before starting the corresponding test.

#### Run the CI exercises one at a time

Use a ready cluster. Each test creates a temporary namespace, verifies the
result and deletes that namespace. The installed controllers stay available
for practice. Check `kubectl --context pluralsight-kubeadm top nodes` between tools.

**Tekton** writes a task result and checks the value in the next task.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["tekton"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=tekton
```

**Argo Workflows** passes the first task's output to the second as an input
artifact. The test uses the Argo CLI to check the execution graph.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["workflows"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=workflows
```

To renew the Workflows UI login, run the following command when the token
expires. It refreshes the active access files for this selection. Copy the complete `workflows.authorization` value from the private
`artifacts/access/credentials.yml` into the [Workflows UI](#open-the-selected-services).
Choose the `argo` namespace.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/hosts/client_access.yml \
  -e '{"certification":"cnpe","certification_addons":["workflows"]}'
```

**Argo Events** sends a webhook through a temporary JetStream bus and verifies
the message in the Job created by the Sensor. The webhook stays internal.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["events"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=events
```

#### Test Argo Rollouts independently

Use a ready cluster. This exercise needs the Rollouts controller and CLI.
It runs without a service mesh, Flagger or a monitoring stack. The playbook
checks the plugin with `kubectl argo rollouts list rollouts -A`.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["rollouts"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=rollouts
```

To watch, start `kubectl --context pluralsight-kubeadm get rollouts -A -w`
in a second terminal after installation and before the test. The test reads
the active and preview Services over HTTP, promotes green over blue, aborts
red and checks that green still serves traffic. It then undoes the aborted
revision, waits for a healthy rollout and deletes the temporary namespace.
The controller stays installed.

The optional dashboard runs on your computer and needs a plugin with
`--address` in `kubectl argo rollouts dashboard --help`. If the option is
missing, use the watch command above. Keep the dashboard on loopback and
select the namespace containing your own Rollout.

```bash
kubectl argo rollouts dashboard --context pluralsight-kubeadm --address 127.0.0.1 --port 3100 -n default
```

#### Test Flagger with Istio and Prometheus

Start with a Ready cluster. For a short practice session, select Flagger
with temporary storage. This installs Istio, its matching Prometheus sample
and Flagger. Metrics Server is optional for measuring node usage.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml \
  -e '{"cnpe_components":["metrics","flagger"],"cnpe_persist_data":false}'
```

Watch `kubectl --context pluralsight-kubeadm get canaries.flagger.app -A -w`
in another terminal, then run the exercise.

```bash
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=flagger
```

1. Flagger initializes blue as the primary. An injected client calls the mesh Service.
2. Istio shifts 25% and then 50% of requests to green. Flagger checks
   `request-success-rate` in Prometheus and promotes green.
3. Red accepts TCP connections but returns HTTP 503 for about 75% of requests.
   Look for a success rate below 95% and the failed-check threshold in the
   Canary events. The expected final phase is `Failed` for red. The test
   checks that red scales down and the Service still returns green.

The test removes its namespace. To inspect traffic while it runs, query
`sum by (destination_workload, response_code) (rate(istio_requests_total{reporter="destination",destination_workload_namespace=~"cnpe-flagger-.*"}[1m]))`
in Prometheus. The standalone sample uses port 30085 on Pluralsight, shared
with the separate OpenTelemetry demo. Run those labs separately.

For persistent monitoring, omit `cnpe_persist_data` when installing Flagger.
The default uses Argo CD, local-path storage and kube-prometheus-stack
on port 30084. Explicitly selecting `monitoring` or `opencost` also uses
the full stack. Use the same selection on subsequent runs to avoid installing
a second Prometheus server. After a host restart, run the
[resume check](#resume-after-each-four-hour-stop). Temporary metrics can
disappear when the Prometheus pod is replaced.

#### Test governance policies

Use a Ready cluster and run each pair in order. The controllers stay installed.
The tests remove the temporary resources they create. These tools have no
browser dashboard and need no NodePort.

**Kyverno** uses the controller's `kyverno` CLI as well as admission webhooks.
Check `kyverno version` against `tool_versions.kyverno` in
[common.yml](../setup/vars/common.yml).

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["kyverno"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=kyverno
```

Watch for a namespaced mutation adding `training: enabled` to an allowed
ConfigMap and a CEL policy denying `blocked-config`. The CLI also checks
positive and negative examples offline. See the [Kyverno CLI guide](https://kyverno.io/docs/subprojects/kyverno-cli/).

**Gatekeeper** creates a [ConstraintTemplate](https://open-policy-agent.github.io/gatekeeper/website/docs/constrainttemplates/)
using Rego v1. Its constraint matches ConfigMaps only in the exercise
namespace. The test requires the specific rejection message for
`environment=production` and verifies that `environment=practice` is admitted.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["gatekeeper"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=gatekeeper
```

**Standalone OPA** evaluates the same environment values as a decision API.
The test sends JSON through the Kubernetes Service proxy. The sample policy
returns true for practice and false for production or a missing environment.
This test assumes the default `cnpe_opa_policy`. Query a decision directly
with the last command.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["opa"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=opa
echo '{"input":{"environment":"practice"}}' | kubectl --context pluralsight-kubeadm create \
  --raw=/api/v1/namespaces/opa/services/opa:http/proxy/v1/data/cnpe/allow -f -
```

#### Test storage, routing and self-service

Run each pair in order on a ready cluster. Stop if a test fails. Each test
removes its temporary namespace and leaves the installed tools running.

**Storage** provisions a local volume, writes a marker, replaces the test
pod and reads the marker again. It then deletes the claim and checks that
the provisioner reclaims the volume.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["storage"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=storage
```

**Traefik** uses the same storage exercise and sends HTTP requests through
both an Ingress and a Gateway API HTTPRoute. The two routes match different
Host headers on port 30000. A browser request to the bare node address can
return 404 because the test removes both routes.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["traefik"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=traefik
```

**Backstage** selects storage automatically. Open `http://HOST:30087/` as
a guest, find `practice-service` in the catalog and check the owner
`group:default/platform`. Under **Create**, run **Practice service request**.
The template records a message in the task log. SQLite data stays on the
worker that holds the `backstage-data` volume. Keep the cluster, claim and
worker disk when resuming a session.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["backstage"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=backstage
```

**Crossplane** uses the `crossplane` CLI on the controller. Check the
[client version](compatibility.md#cnpe-components) before the test.
The exercise installs a temporary namespaced API and Composition, submits
a `PracticeApp` and checks the resulting ConfigMap and readiness condition.
It rejects an empty message and verifies that a changed request updates the ConfigMap.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["crossplane"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=crossplane
```

#### Practise a scanned self-service release

On a ready cluster, install Tekton and Crossplane. The exercise also
requires the [Crossplane CLI](compatibility.md#cnpe-components) on the
controller. If both components are ready, run just the second command.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml \
  -e '{"cnpe_components":["tekton","crossplane"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=delivery
```

Read the output in order. In the first PipelineRun, KubeLinter rejects
the writable root filesystem. Neither the request nor the consumer should
exist. In the second, the read-only container passes. The pipeline submits
a namespaced request to Crossplane and starts the consumer. Its log must
contain the value from the generated ConfigMap. The final check changes
the request and verifies that Crossplane reconciles the new value.

This exercise checks one manifest rule. Use the separate supply-chain drill
for image vulnerabilities and signatures. The test removes its temporary
API, Composition and namespace. It leaves the controllers installed.
For independent practice, rebuild the workflow with your own API and test
a different rule before comparing with [the release task](../tests/tasks/delivery.yml)
and [the platform API](../tests/tasks/crossplane.yml).

**Try this variation in 30 minutes.** In a new practice namespace, accept
a `plan` field with exactly two values, `small` and `medium`. Map the value
to a ConfigMap named after the request. Use a pipeline parameter to submit
two requests. Confirm that changing the first request updates only its own
ConfigMap. Submit `large` and confirm rejection at the API. Give the pipeline
identity permission to submit requests without granting it Secret access.
Delete the requests before removing your Composition and API definition.

Study [Crossplane schemas](https://docs.crossplane.io/latest/composition/composite-resource-definitions/),
[Compositions](https://docs.crossplane.io/latest/composition/compositions/) and
[Tekton PipelineRuns](https://tekton.dev/docs/pipelines/pipelineruns/) before
the timed attempt. Check the installed API fields with `kubectl explain`.

#### Test observability and costs

Start with monitoring. This lab uses Argo CD to reconcile the
`kube-prometheus-stack` Helm chart so you can practise GitOps. Prometheus,
Alertmanager and Grafana can run independently of Argo CD. The playbook
registers the chart's APIs before starting the operator on Pluralsight and
uses local storage by default. When adding monitoring or OpenCost, the
playbook checks an existing Argo CD installation. Select `argocd` explicitly
to reapply its manifests after a configuration change.

The monitoring test scrapes an instrumented application,
evaluates a recording rule, checks a test alert in Alertmanager and checks
the Grafana database.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["monitoring"]}'
kubectl --context pluralsight-kubeadm -n argocd get application kube-prometheus-stack
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=monitoring
```

Install Jaeger before the Collector. The Collector detects the Jaeger and
Prometheus Services during installation. Rerun the Collector install if you
added a backend later. The test sends OTLP traffic and looks up the exact
trace ID in Jaeger and a labelled gauge in Prometheus. In Grafana Explore,
select Prometheus and query `certification_requests` for the last 15 minutes.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["jaeger"]}'
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["otel"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=otel
```

Install OpenCost last. Allow several scrapes for the first allocations.
OpenCost uses the chart's [sample pricing model](https://opencost.io/docs/configuration/on-prem/)
for practice. The estimates are independent of your Pluralsight bill.
Compare the `kube-system` namespace in the UI with the internal API result.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["opencost"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=opencost
```

After these installs, verify the monitoring, Jaeger and OpenCost URLs and
save the current Grafana login in the controller's private access directory.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/hosts/client_access.yml \
  -e '{"certification":"cnpe","certification_addons":["monitoring","jaeger","opencost"]}'
```

Use the [local port forward](#open-the-selected-services) for Grafana sign-in.

#### Test service mesh policies

**Istio** tests default and header-based routing, strict mTLS, an authorization
denial and external ingress. Add Bookinfo for the sample application and open
`http://HOST:30088/productpage`. Refresh the page to compare review versions.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["istio"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=istio
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["bookinfo"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=bookinfo
```

**Linkerd** can run independently. The test applies the
[authenticated inbound policy](https://linkerd.io/docs/reference/authorization-policy/),
compares a meshed request with a plaintext request and inspects the backend
proxy's metrics. Only one mesh should inject proxies into any workload.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/cnpe_tools.yml -e '{"cnpe_components":["linkerd"]}'
ansible-playbook -i inventories/pluralsight.ini tests/ci.yml -e ci_tool=linkerd
```

#### Open the selected services

Each installer configures its browser Service. Replace `HOST` with the
control plane's `ansible_host` in [the inventory](../inventories/pluralsight.ini).
Only installed tools have a URL. List the active NodePorts with

```bash
kubectl --context pluralsight-kubeadm get services -A --field-selector=spec.type=NodePort
```

To refresh the URLs and credentials, run `setup/hosts/client_access.yml`
with `certification_addons` for the services already installed. For example,
after installing the three mesh components, run

```bash
ansible-playbook -i inventories/pluralsight.ini setup/hosts/client_access.yml \
  -e '{"certification":"cnpe","certification_addons":["istio","bookinfo","linkerd"]}'
```

Each dashboard selection replaces `artifacts/access/current.yml` and
`artifacts/access/credentials.yml`. Include all the dashboards you want listed. Use the
[Argo CD](#practise-gitops-recovery-on-pluralsight),
[Workflows](#run-the-ci-exercises-one-at-a-time) or
[monitoring](#test-observability-and-costs) example for those groups.
The combined `istio` and `monitoring` access selection also configures Kiali
on port 30095 in the home lab only.

The cluster playbook restricts [Pluralsight browser ports](https://help.pluralsight.com/hc/en-us/articles/24393014172052-Cloud-servers#common-solutions)
to the source IPv4 address seen over SSH and the three nodes. Run the following
command if the rules are missing or your public IP changes, for example after
changing Wi-Fi or VPN. The browser and SSH controller must use the same public IP.

```bash
ansible-playbook -i inventories/pluralsight.ini setup/hosts/firewall.yml --tags dashboard_access
```

| Install selection | Browser URL | Use |
| --- | --- | --- |
| `traefik` | `http://HOST:30000/` | Use the host and path of a configured Ingress or HTTPRoute. |
| `argocd` | `https://HOST:30080/` | Sign in as `admin`. The playbook verifies the lab certificate. |
| `monitoring` | `http://HOST:30081/` | Alertmanager |
| `workflows` | `https://HOST:30082/workflows/argo` | Argo Workflows, using the `certification-ui` token in namespace `argo` |
| `jaeger` | `http://HOST:30083/` | Trace search |
| `monitoring` | `http://HOST:30084/` | Prometheus queries and scrape targets |
| Standalone Istio Prometheus for Flagger | `http://HOST:30085/` | Mesh traffic and success rates |
| Separate `setup/addons/otel_demo.yml` | `http://HOST:30085/` | Demo storefront and embedded dashboards |
| `monitoring` | `http://HOST:30086/` | Grafana |
| `backstage` | `http://HOST:30087/` | Guest sign-in |
| `bookinfo` | `http://HOST:30088/productpage` | Sample application through Istio |
| `opencost` | `http://HOST:30089/` | Cost allocation |

Check for port conflicts before combining labs. The OpenTelemetry Demo and
standalone Istio Prometheus both use 30085. Rancher uses 30082 and 30083,
which overlap with Workflows and Jaeger. Choose one service per NodePort.

Browsers may warn about self-signed lab certificates. Compare the Argo CD
certificate with `artifacts/access/argocd-server.crt` after access setup. For a new install,
`argocd admin initial-password --context pluralsight-kubeadm -n argocd` reads the
initial password. Check the Workflows certificate against
`artifacts/access/argo-server.crt`. For Workflows, use `kubectl --context pluralsight-kubeadm -n argo create token certification-ui`
and enter the result as a Bearer token.

Anyone sharing the allowed public IP may reach these ports. HTTP traffic is
unencrypted. For Grafana sign-in, forward the Service and open
`http://localhost:3000`. Use the administrator password from the
`kube-prometheus-stack-grafana` Secret in `monitoring`.

```bash
kubectl --context pluralsight-kubeadm -n monitoring port-forward svc/kube-prometheus-stack-grafana 3000:80
```

#### Inspect controllers and APIs without a browser

These installations use Kubernetes resources for practice. Run the relevant
command after installing its component. Empty results are expected after
the temporary exercise resources have been removed.

| Component | What runs | Command on the controller |
| --- | --- | --- |
| Metrics Server | Collects node and pod usage for the aggregated API | `kubectl --context pluralsight-kubeadm top nodes` |
| Argo CD | Reconciles Applications from Git | `kubectl --context pluralsight-kubeadm get applications.argoproj.io -A` |
| Flux | Reconciles Git sources, Kustomizations and Helm releases | `kubectl --context pluralsight-kubeadm get gitrepositories,kustomizations,helmreleases -A` |
| Tekton Pipelines | Runs tasks and pipelines without a separate Dashboard installation | `kubectl --context pluralsight-kubeadm get pipelineruns,taskruns -A` |
| Argo Workflows | Runs workflows and serves the UI through HTTPS on port 30082 | `kubectl --context pluralsight-kubeadm get workflows.argoproj.io -A` |
| OpenTelemetry Collector | Receives OTLP internally on ports 4317 and 4318 | `kubectl --context pluralsight-kubeadm -n opentelemetry get svc otel-collector` |
| Istio | Routes application traffic through the gateway | `kubectl --context pluralsight-kubeadm -n istio-system get deploy,svc` |
| Linkerd | Manages proxy injection, service discovery and identity | `kubectl --context pluralsight-kubeadm -n linkerd get deploy` |
| Crossplane | Reconciles platform resources using compositions and functions | `kubectl --context pluralsight-kubeadm get compositions.apiextensions.crossplane.io,functions.pkg.crossplane.io` |

## Verify, reset and clean up

For a full profile, use the same inventory and profile as setup. For a
selective CNPE installation, run the matching `tests/gitops.yml` or
`tests/ci.yml` command from the group above.

For example, verify an existing local CKAD lab with

```bash
ansible-playbook -i setup/inventory tests/certification.yml \
  -e @profiles/certifications/ckad.yml
```

Change the profile for CKA, CKS or CNPE. The Linux equivalent is in the
[Linux guide](linux-certifications.md#verify-and-repeat). Reconcile the profile
to repair its managed baseline; use a fresh VM run for a deliberate full reset.
Read the checks recorded under `artifacts/certification-results/`.

- [Pause or start local VMs](../README.md#maintenance)
- [Reset the Pluralsight cluster](#reset-an-existing-cloud-lab-when-you-need-a-clean-cluster)
- [Remove both Linux guests or clear controller caches](linux-certifications.md#stop-destroy-and-reclaim-space)
- [Destroy every managed local lab VM](../README.md#destroy-the-lab-and-reclaim-disk-space)
