# Lab VMs from config/lab.yml (labs.<lab>.vms). Each disk image (unpacked on
# this machine by scripts/ova-unpack.sh) is uploaded to the node's import
# storage and imported as the VM's disk. VMs are built stopped: starting and
# stopping labs is scripts/lab-ctl.sh's job, so OpenTofu ignores power state.

locals {
  lab_vms = merge([
    for lab_name, lab in local.lab.labs : {
      for vm in lab.vms : vm.name => merge(vm, { lab = lab_name })
    }
  ]...)

  # VMs from disk images; the cloud_init: true ones are in cloud_vms.tf. The
  # defaults suit a VirtualBox export: BIOS, SATA (AHCI) disks and an e1000 NIC,
  # the hardware VirtualBox emulates by default, so the guest has the drivers.
  image_vm_defaults = { os = "l26", firmware = "bios", bus = "sata", nic = "e1000", mac = null, tpm = false, agent = false }
  image_vms = {
    for name, vm in local.lab_vms : name => merge(local.image_vm_defaults, vm) if !try(vm.cloud_init, false)
  }

  lab_disks = merge([
    for name, vm in local.image_vms : {
      for i, d in try(vm.disks, []) : "${name}-${i}" => merge(d, {
        node = vm.node
        path = abspath("${path.module}/../${d.image}")
      })
    }
  ]...)
}

resource "proxmox_virtual_environment_file" "disk_image" {
  for_each = local.lab_disks

  node_name      = each.value.node
  datastore_id   = local.lab.storage.files
  content_type   = "import"
  timeout_upload = 3600

  source_file {
    path      = each.value.path
    file_name = "${each.key}${lower(regex("\\.[A-Za-z0-9]+$", each.value.image))}"
    checksum  = fileexists(each.value.path) ? filesha256(each.value.path) : null
  }

  lifecycle {
    precondition {
      # Proxmox imports only these, and matches the extension case-sensitively
      # (file_name above is lower-cased). An .ova must be unpacked first.
      condition     = can(regex("(?i)\\.(raw|qcow2|vmdk)$", each.value.image))
      error_message = "${each.value.image}: Proxmox imports only .raw, .qcow2 and .vmdk disk images (an .ova goes through scripts/ova-unpack.sh)."
    }
    precondition {
      # make plan-offline (make check, CI) has no artifacts/: var.offline_check
      condition     = var.offline_check || fileexists(each.value.path)
      error_message = "${each.value.image} does not exist: run scripts/ova-unpack.sh on the OVA first."
    }
  }
}

resource "proxmox_virtual_environment_vm" "lab" {
  for_each = local.image_vms

  node_name   = each.value.node
  vm_id       = each.value.vmid
  name        = each.key
  description = "${each.value.lab} lab. Disks imported from ${join(", ", [for d in try(each.value.disks, []) : d.image])}. Managed by terraform/vms.tf."
  tags        = sort(["lab", each.value.lab])
  pool_id     = proxmox_virtual_environment_pool.lab[each.value.lab].pool_id

  started         = false
  on_boot         = false
  stop_on_destroy = true

  bios          = each.value.firmware == "efi" ? "ovmf" : "seabios"
  scsi_hardware = "virtio-scsi-single"
  boot_order    = ["${each.value.bus}0"]

  operating_system {
    type = each.value.os
  }

  cpu {
    cores = each.value.cores
    type  = "x86-64-v2-AES"
  }

  memory {
    dedicated = each.value.memory
  }

  dynamic "disk" {
    for_each = { for i, d in try(each.value.disks, []) : i => d }
    content {
      interface    = "${each.value.bus}${disk.key}"
      datastore_id = local.lab.storage.vm
      import_from  = proxmox_virtual_environment_file.disk_image["${each.key}-${disk.key}"].id
      size         = disk.value.size_gb
      discard      = "on"
    }
  }

  dynamic "efi_disk" {
    for_each = each.value.firmware == "efi" ? [1] : []
    content {
      datastore_id      = local.lab.storage.vm
      type              = "4m"
      pre_enrolled_keys = false
    }
  }

  dynamic "tpm_state" {
    for_each = each.value.tpm ? [1] : []
    content {
      datastore_id = local.lab.storage.vm
      version      = "v2.0"
    }
  }

  network_device {
    bridge      = each.value.vnet
    model       = each.value.nic
    mac_address = each.value.mac
    # A virtio NIC can take the vnet's MTU (1450 on VXLAN); emulated NICs cannot.
    mtu = local.vxlan && each.value.nic == "virtio" ? 1 : null
  }

  agent {
    enabled = each.value.agent
  }

  lifecycle {
    ignore_changes = [started]

    precondition {
      condition     = length(try(each.value.disks, [])) > 0
      error_message = "${each.key}: a VM from disk images needs disks (from scripts/ova-unpack.sh or scripts/kali-fetch.sh), or cloud_init: true to build it from the Debian cloud image."
    }
    precondition {
      condition     = contains(keys(local.nodes), each.value.node)
      error_message = "${each.key}: node '${each.value.node}' is not in ansible/inventory/hosts.yml."
    }
    precondition {
      condition     = contains(keys(local.lab.sdn.vnets), each.value.vnet)
      error_message = "${each.key}: vnet '${each.value.vnet}' is not in sdn.vnets."
    }
    precondition {
      condition     = contains(["bios", "efi"], each.value.firmware)
      error_message = "${each.key}: firmware must be bios or efi."
    }
    precondition {
      condition     = contains(["sata", "scsi", "virtio"], each.value.bus)
      error_message = "${each.key}: bus must be sata, scsi or virtio (the interfaces the provider can import to)."
    }
  }

  depends_on = [proxmox_sdn_applier.lab]
}
