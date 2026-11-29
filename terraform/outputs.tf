output "sdn" {
  description = "The lab zone and its vnets."
  value = {
    zone  = local.lab.sdn.zone
    type  = local.lab.sdn.type
    vnets = { for id, v in proxmox_sdn_vnet.lab : id => v.tag }
  }
}

output "gateway" {
  description = "The lab gateway container; configure it next with ansible/playbooks/lab-gateway.yml."
  value = {
    vmid   = proxmox_virtual_environment_container.gateway.vm_id
    node   = local.lab.gateway.node
    lan_ip = local.gateway_lan_ip
    nets   = { for i, n in local.gateway_nets : "eth${i}" => "${n.vnet} ${n.address}" }
  }
}

output "observability" {
  description = "The observability VM; configure it next with ansible/playbooks/observability.yml."
  value = local.obs_enabled ? {
    vmid        = local.obs.vmid
    node        = local.obs.node
    address     = local.obs_ip
    grafana_url = "http://${local.obs.hostname}.${local.lab.gateway.domain}:3000"
  } : null
}

# The 16 GB-per-node ceiling (docs/01-hardware.md) leaves about 12 GB for guests.
# This is what config/lab.yml gives them, per node: infra runs all the time, each
# lab only while it is started.
output "guest_memory_mb" {
  description = "Guest memory per node from config/lab.yml, in MB: always-on infra (labgw, obs), then each lab while it runs."
  value = {
    for node in sort(keys(local.nodes)) : node => merge(
      {
        infra = sum(concat(
          [node == local.lab.gateway.node ? proxmox_virtual_environment_container.gateway.memory[0].dedicated : 0],
          [local.obs_enabled && try(local.obs.node, null) == node ? local.obs.memory : 0],
        ))
      },
      { for lab_name, lab in local.lab.labs : lab_name => sum(concat([0], [for vm in lab.vms : vm.memory if vm.node == node])) },
    )
  }
}
