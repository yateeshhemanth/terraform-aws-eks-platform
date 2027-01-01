# Karpenter NodePool example

`nodepool.yaml` has one EC2NodeClass and one NodePool. The role, cluster name and discovery tags in it match `platform-dev`. Change them for another cluster. The node role name is the `node_role_name` output of `modules/karpenter`.

## Why this isn't a Terraform resource

The Kubernetes and kubectl providers look up the schema of a custom resource when they plan a `kubernetes_manifest`. The Karpenter CRDs only exist after the Karpenter chart is installed. On the first run of a new environment the CRDs aren't there yet, so `terraform plan` fails with a "no matches for kind" or REST mapping error, even though the apply would have installed the chart first.

There are ways around it, and none of them are nice:

- Apply in two steps: first the module that installs Karpenter, then a separate root with the manifests. This works, but it splits one environment into two applies that have to run in order.
- Use `kubectl_manifest` from the gavinbunney provider with a server-side plan workaround, or turn off manifest validation. Plans then stop checking the manifest at all.
- Install the CRDs ahead of time with a separate chart.

For a reference setup I kept the manifests as plain YAML and apply them with kubectl once the controller is running:

```bash
kubectl apply -f examples/karpenter/nodepool.yaml
kubectl get nodepools,ec2nodeclasses
```

The controller itself runs on the managed node group. Karpenter can't launch the node it runs on, so keep at least one managed node group for it and for CoreDNS.
