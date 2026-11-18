# Proxmox cloud-init VM creator

An interactive Bash script that creates a ready-to-boot UEFI VM on Proxmox VE from a cloud image, with cloud-init user, password and DHCP networking configured.

## Requirements

- A Proxmox VE host and a shell on it with permission to run `qm` (normally root)
- A cloud image file already on the host (for example a `.qcow2` or `.img` Ubuntu or Debian cloud image)
- A storage target such as `local-lvm`, and a bridge named `vmbr0`

## Usage

```bash
chmod +x create_vm.sh
./create_vm.sh
```

The script asks for:

| Prompt | Example |
|---|---|
| VM ID | `9012` |
| VM name | `ubuntu-template` |
| Memory (MiB) | `2048` |
| CPU cores | `2` |
| Source image path | `/var/lib/vz/template/iso/jammy-server-cloudimg-amd64.img` |
| Target storage | `local-lvm` |
| Final disk size | `50G` |
| Cloud-init username and password | (password input is hidden) |

When it finishes, start the VM with `qm start <VMID>`.

## What it does

1. Checks that the image file exists and stops on any error (`set -e`).
2. Creates the VM shell: UEFI (OVMF), `x86-64-v3` CPU, virtio network on `vmbr0` with the firewall on, virtio-scsi-single controller, QEMU guest agent enabled, standard VGA.
3. Adds an EFI disk with pre-enrolled keys.
4. Imports the image and attaches it as `scsi0` with discard and iothread enabled.
5. Resizes the disk to the requested size.
6. Adds a cloud-init drive, sets the user and password, uses DHCP, and sets the boot order to `scsi0`, `ide2`, `net0`.

## Notes and limitations

- The attach step assumes the imported disk is named `vm-<VMID>-disk-1`. If your storage names it differently, adjust the script.
- The cloud-init password is passed on the `qm` command line, so it is briefly visible in the process list on the host. For anything shared, prefer SSH keys.
- No input validation beyond the image path check. Choose a VM ID that is not already in use.
- You can convert the finished VM to a template with `qm template <VMID>`.

## License

No license has been declared.
