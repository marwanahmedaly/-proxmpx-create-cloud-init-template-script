#!/bin/bash
set -e # Exit immediately if any command fails

echo "--- Proxmox VM Creator (Cloud-Init & VGA Fix) ---"

# 1. Get User Inputs
read -p "Enter VM ID (e.g., 9012): " VMID
read -p "Enter VM Name: " VMNAME
read -p "Enter Memory in MiB (e.g., 2048): " MEMORY
read -p "Enter CPU Cores: " CORES
read -p "Enter Source Image Path: " IMG_PATH
read -p "Enter Target Storage (e.g., local-lvm): " STORAGE
read -p "Enter Final Disk Size (e.g., 50G): " DISK_SIZE
read -p "Enter Cloud-Init Username: " CI_USER
read -s -p "Enter Cloud-Init Password: " CI_PASS
echo ""

# --- VALIDATION ---
if [ ! -f "$IMG_PATH" ]; then
    echo "ERROR: File '$IMG_PATH' not found! Check the path and try again."
    exit 1
fi

# 2. Create the VM Shell
echo "Step 1: Creating VM shell..."
qm create $VMID --name "$VMNAME" --memory $MEMORY --cores $CORES --cpu x86-64-v3 \
  --net0 virtio,bridge=vmbr0,firewall=1 --scsihw virtio-scsi-single \
  --bios ovmf --machine pc --agent enabled=1 --vga std

# 3. Add EFI Disk
echo "Step 2: Adding EFI disk..."
qm set $VMID --efidisk0 ${STORAGE}:0,pre-enrolled-keys=1

# 4. Import the Disk
echo "Step 3: Importing disk image..."
qm importdisk $VMID "$IMG_PATH" $STORAGE

# 5. Attach the Imported Disk
echo "Step 4: Attaching disk to SCSI0..."
qm set $VMID --scsi0 ${STORAGE}:vm-${VMID}-disk-1,discard=on,iothread=1

# 6. Resize the Disk
echo "Step 5: Resizing disk to $DISK_SIZE..."
qm resize $VMID scsi0 $DISK_SIZE

# 7. Setup Cloud-Init and Boot Order
echo "Step 6: Applying Cloud-Init and Boot settings..."
qm set $VMID --ciuser "$CI_USER"
qm set $VMID --cipassword "$CI_PASS"
qm set $VMID --ipconfig0 ip=dhcp
qm set $VMID --ide2 ${STORAGE}:cloudinit
qm set $VMID --boot "order=scsi0;ide2;net0"

echo "--- SUCCESS! ---"
echo "VM $VMID is ready. Start it with 'qm start $VMID'"
