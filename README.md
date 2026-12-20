# kubectl-helm-action

Run Helm and kubectl commands in a GitHub Actions Docker step on Linux amd64 or arm64.
The image includes Helm v4.3.1, kubectl v1.35.12 and Mike Farah's yq v4.40.5.
The Docker build verifies each download's SHA-256 checksum and prints its version.

| Cluster | Kubernetes |
| --- | --- |
| `do-fra1-nerdy-pro-cluster` | `v1.34.10` |
| `twc-nerdy-cluster` | `v1.34.3+k0s` |
| `twc-nerdy-prorucluster` | `v1.35.2+k0s` |

Both selected tools cover these versions under the
[Helm support policy](https://helm.sh/docs/topics/version_skew/) and
[Kubernetes version skew policy](https://kubernetes.io/releases/version-skew-policy/).
Check the three server versions again before publishing.

## Usage

Set `with.args` to a trusted shell program, using a folded YAML scalar for a
single command or a literal scalar for several commands. The action passes
that program to `sh -e` and reports the resulting shell status. In a pipeline,
the final command determines the status. Pass untrusted values through
environment variables and quote their expansions inside the program.

```yaml
- name: Deploy
  uses: nerdy-pro/kubectl-helm-action@<reviewed-full-commit-sha>
  with:
    args: >-
      helm upgrade --install app ./chart
      --kubeconfig=config.yaml -n app --create-namespace
      --wait=watcher --timeout 5m --rollback-on-failure
```

The action leaves readiness, timeout and rollback policy to the caller.
`--wait=watcher` waits for supported resource readiness and needs the
corresponding read and watch permissions. Choose an explicit `--timeout`
that covers image pulls and readiness. Use `--wait-for-jobs` when ordinary
Jobs must finish before the deployment succeeds. The action does not check
cert-manager certificate issuance or application-specific health by itself.

`--rollback-on-failure` can restore a previous Helm revision after an
unsuccessful upgrade. It cannot undo external side effects such as schema
or data migrations, changes by operators, or hook effects. Review those
separately before deploying and plan how to recover them. For a first
install there is no previous revision to restore. When upgrading an existing
Helm 3 release, review the
[Helm 4 upgrade guidance](https://helm.sh/docs/overview/#upgrading-to-helm-4),
including resource ownership. First installs default to server-side apply.
Existing Helm 3 releases default to their previous client-side apply method.
Validate upgrades against existing release history in isolation. Reverting the action SHA changes the
tools for future runs. It does not roll back a release or its data.

## Verify and roll out

Run `tests/smoke.sh` with Docker and kind v0.31.0. It uses a disposable
cluster and kubeconfig and verifies quoted and multiline inputs, the exact
failure status, first install, an upgrade with no rollout, an image upgrade
and the rollback after a failed image pull. It also checks YAML parsing with yq.
In a separate namespace, the previous image installs a release with Helm 3.13.3.
Helm 4 then upgrades it and rolls back to revision 1. The test checks the
Deployment UID, Helm ownership metadata, running image and release history.
Set `KIND` to the kind binary
path or set `KIND_NODE_IMAGE` to test another supported Kubernetes version.

1. Publish the reviewed candidate commit to a separate release ref so
   existing `@master` callers keep their current behavior. Use the complete
   candidate commit SHA in each workflow after the candidate passes CI.
2. Stage the two ClusterIssuer repositories with their existing chart
   arguments and confirm the complete rendered ClusterIssuer objects match
   the previous tool version. Update the dry-run and deployment workflow
   references together, first in `nerdy-pro/nerdy-cluster-issuer` and then
   in `nerdy-pro/timeweb-nerdy-pro-ru-cluster-issuer`. Inspect the dry run
   before enabling a deployment on each repository.
3. Restore `00afa7d4990be99505491ba07c31cf50ce11319c` in both workflows
   of a repository to revert its action version. Use the existing release
   procedure if any workloads also need to be restored.
