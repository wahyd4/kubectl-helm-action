#!/usr/bin/env bash
set -euo pipefail

cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
kind=${KIND:-kind}
node_image=${KIND_NODE_IMAGE:-kindest/node:v1.35.0@sha256:452d707d4862f52530247495d180205e029056831160e22870e37e3f6c1ac31f}
temp_dir=$(mktemp -d)
cluster="helm-action-$(basename "$temp_dir" | tr '[:upper:]' '[:lower:]' | tr -cd '[:alnum:]')"
action_image="$cluster:local"
legacy_image=dtzar/helm-kubectl:3.13@sha256:02604339c977f31a6961bd958c64550378f866a2a955e74305afc618a19c7939
export KUBECONFIG="$temp_dir/kubeconfig"
cleanup() {
    "$kind" delete cluster --name "$cluster" || true
    docker image rm "$action_image" >/dev/null 2>&1 || true
    rm -rf "$temp_dir"
}
trap cleanup EXIT

docker build --progress=plain -t "$action_image" .
helm_version=$(docker run --rm "$action_image" 'helm version --template "{{.Version}}"')
kubectl_version=$(docker run --rm "$action_image" 'kubectl version --client -o json | jq -r .clientVersion.gitVersion')
test "$helm_version" = v4.3.1
test "$kubectl_version" = v1.35.12
echo "Verified Helm $helm_version and kubectl $kubectl_version"
docker run --rm "$action_image" 'yq --version | grep -F "version v4.40.5"
    echo "name: smoke" | yq -e ".name == \"smoke\"" -'
docker run --rm -e INPUT_ARGS=$'value="two words"\ntest "$value" = "two words"' "$action_image"
status=0
docker run --rm "$action_image" $'sh -c "exit 37"\ntrue' || status=$?
test "$status" -eq 37
echo "Verified quoted multiline input and exit status $status"

"$kind" create cluster --name "$cluster" --image "$node_image" --wait 120s
"$kind" get kubeconfig --name "$cluster" --internal > "$KUBECONFIG"

initial_image=busybox:1.36.1
upgrade_image=busybox:1.37.0
for workload_image in "$initial_image" "$upgrade_image"; do
    docker pull "$workload_image"
    "$kind" load docker-image "$workload_image" --name "$cluster"
done

run_in_cluster() {
    docker run --rm --network kind \
        -e KUBECONFIG=/kubeconfig \
        -v "$KUBECONFIG:/kubeconfig:ro" \
        -v "$PWD/tests/chart:/chart:ro" \
        "$@"
}

run_action() {
    run_in_cluster "$action_image" "$1"
}

deploy() {
    run_action "helm upgrade --install smoke /chart -n smoke --create-namespace \
        --wait=watcher --timeout $2 --rollback-on-failure --set-string image=$1"
}

assert_deployed() {
    local namespace=${2:-smoke} actual_image
    run_action "kubectl -n $namespace rollout status deployment/smoke --timeout=90s"
    actual_image=$(run_action "kubectl -n $namespace get deployment smoke -o jsonpath='{.spec.template.spec.containers[0].image}'")
    test "$actual_image" = "$1"
    run_action "helm status smoke -n $namespace -o json | jq -e '.info.status == \"deployed\"' >/dev/null"
}

echo 'First install'
deploy "$initial_image" 90s
assert_deployed "$initial_image"

echo 'Upgrade without manifest changes'
previous_generation=$(run_action 'kubectl -n smoke get deployment smoke -o jsonpath="{.metadata.generation}"')
deploy "$initial_image" 90s
assert_deployed "$initial_image"
test "$(run_action 'kubectl -n smoke get deployment smoke -o jsonpath="{.metadata.generation}"')" = "$previous_generation"

echo 'Upgrade to an available image'
deploy "$upgrade_image" 90s
assert_deployed "$upgrade_image"

echo 'Upgrade to an unavailable image and restore the previous image'
status=0
failure_output=$(deploy registry.invalid/smoke/unavailable:1 45s 2>&1) || status=$?
printf '%s\n' "$failure_output"
test "$status" -eq 1
printf '%s\n' "$failure_output" | grep -iq 'rolled back'
run_action "helm history smoke -n smoke -o json | jq -e 'any(.[]; .status == \"failed\")' >/dev/null"
assert_deployed "$upgrade_image"

echo 'Install with Helm 3, upgrade with Helm 4 and roll back to the Helm 3 revision'
run_in_cluster --entrypoint helm "$legacy_image" install smoke /chart -n migration \
    --create-namespace --wait --timeout 90s --set-string image="$initial_image"
assert_deployed "$initial_image" migration
deployment_uid=$(run_action 'kubectl -n migration get deployment smoke -o jsonpath="{.metadata.uid}"')

assert_migration_ownership() {
    run_action "kubectl -n migration get deployment smoke -o json | jq -e '
        .metadata.uid == \"$deployment_uid\" and
        .metadata.labels[\"app.kubernetes.io/managed-by\"] == \"Helm\" and
        .metadata.annotations[\"meta.helm.sh/release-name\"] == \"smoke\" and
        .metadata.annotations[\"meta.helm.sh/release-namespace\"] == \"migration\"' >/dev/null"
}

run_action "helm upgrade smoke /chart -n migration --wait=watcher --timeout 90s --set-string image=$upgrade_image"
assert_deployed "$upgrade_image" migration
assert_migration_ownership
run_action 'helm rollback smoke 1 -n migration --wait=watcher --timeout 90s'
assert_deployed "$initial_image" migration
assert_migration_ownership
run_action "helm history smoke -n migration -o json | jq -e '
    map([.revision, .status]) == [[1, \"superseded\"], [2, \"superseded\"], [3, \"deployed\"]]'"
