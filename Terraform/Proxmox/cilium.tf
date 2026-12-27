resource "helm_release" "cilium" {
  name             = "cilium"
  repository       = "https://helm.cilium.io"
  chart            = "cilium"
  version          = var.cilium_version
  namespace        = "kube-system"
  create_namespace = false

  values = [yamlencode({
    kubeProxyReplacement = true
    k8sServiceHost       = "localhost"
    # kubePrism port
    k8sServicePort = 7445

    # Cilium's device matcher is NOT regex - it's a plain name or an
    # iptables-style trailing "+" wildcard (comma-separated for multiple
    # patterns). "^enp+|^eth+" was invalid syntax and almost certainly
    # matched nothing, which is why direct-routing-device auto-detection
    # kept failing even after routingMode/nodePort.directRoutingDevice were
    # added below - enp6s18 (confirmed identical across all 3 nodes via
    # Modules/Talos/outputs.tf's IP-discovery debugging) matches "enp+".
    devices = "enp+,eth+"

    # Explicit tunnel/vxlan mode, not native routing - pod-to-pod routing
    # doesn't need to know which physical NIC each node has.
    routingMode    = "tunnel"
    tunnelProtocol = "vxlan"

    # Separate from pod-to-pod routing mode: kubeProxyReplacement's eBPF
    # NodePort/LoadBalancer datapath (and bpf.lbExternalClusterIP below) needs
    # its own "direct routing device" regardless of tunnel vs native mode.
    nodePort = {
      directRoutingDevice = "enp+,eth+"
    }

    l2announcements = {
      enabled              = true
      leaseDuration        = "25s"
      leaseRenewalDeadline = "15s"
      leaseRetryPeriod     = "8s"
    }

    externalIPs = {
      enabled = true
    }

    k8sClientRateLimit = {
      qps   = 3000
      burst = 20000
    }

    securityContext = {
      privileged = true

      capabilities = {
        # enable all except for SYS_MODULE, which is not supported in Talos
        ciliumAgent = [
          "CHOWN",
          "KILL",
          "NET_ADMIN",
          "NET_RAW",
          "IPC_LOCK",
          "SYS_ADMIN",
          "SYS_RESOURCE",
          "DAC_OVERRIDE",
          "FOWNER",
          "SETGID",
          "SETUID",
          "SYSLOG"
        ]
        cleanCiliumState = [
          "NET_ADMIN",
          "SYS_ADMIN",
          "SYS_RESOURCE"
        ]
      }
    }

    ipam = {
      mode = "kubernetes"
    }

    # running multus adds a second CNI plugin to the kubelet, which causes Cilium to fail to install unless
    # the exclusive flag is set to false. This is because Cilium will try to take over
    cni = {
      exclusive = false
    }

    cgroup = {
      autoMount = {
        enabled = false
      }
      hostRoot = "/sys/fs/cgroup"
    }

    # Restart agent/operator/envoy pods automatically when cilium-config changes
    # (prevents deadlock where cilium-agent waits for Envoy CRDs that a stale
    # cilium-operator never registered).
    rollOutCiliumPods = true

    # Remove the node.cilium.io/agent-not-ready taint automatically once Cilium
    # is running on each node so pods can be scheduled.
    operator = {
      removeCiliumNodeTaints = true
      rollOutPods            = true
    }

    envoy = {
      rollOutPods = true
    }

    hubble = {
      enabled = true
      relay = {
        enabled = true
      }
      ui = {
        enabled = true
      }
    }

    # TC-level fallback for ClusterIP access from the host network namespace -
    # the kube-apiserver (hostNetwork static pod) on Talos runs in a cgroup
    # namespace that Cilium's socket LB hook cannot see, so webhook calls to
    # ClusterIP services would otherwise time out.
    bpf = {
      lbExternalClusterIP = true
    }

    # Enable Cilium Gateway API controller (requires Gateway API v1.2.0 CRDs
    # installed first via Applications/Gateway-API/gateway-api-crds.yaml).
    # Custom GatewayClasses (cilium-private and cilium-public) are managed via
    # ArgoCD rather than creating the default "cilium" GatewayClass.
    gatewayAPI = {
      enabled = true
      gatewayClass = {
        create = "false"
      }
    }
  })]

  timeout = 500

  depends_on = [talos_cluster_kubeconfig.this]
}
