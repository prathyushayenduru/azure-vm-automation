
#!/bin/bash

set -euo pipefail

# Azure configuration
RG="VM-Automation-RG2"
LOCATION="southindia"
VNET="VM-Automation-VNet"
SUBNET="VM-Subnet"
VM="Automation-Linux-VM2"
VM_SIZE="Standard_D2s_v5"
ADMIN_USER="azureuser"
OS_DISK="${VM}-OSDisk"

VM_CREATED=false

cleanup() {
    exit_code=$?

    if [[ "$VM_CREATED" == "true" ]]; then
        echo "Checking whether VM needs emergency deallocation..."

        az vm deallocate \
          --resource-group "$RG" \
          --name "$VM" || echo "WARNING: Automatic deallocation failed."
    fi

    return "$exit_code"
}

trap cleanup EXIT


# SSH public key must be supplied as an environment variable
: "${SSH_PUBLIC_KEY:?Set SSH_PUBLIC_KEY before running}"

echo "Creating Resource Group..."

az group create \
  --name "$RG" \
  --location "$LOCATION"

echo "Creating VNet and Subnet..."

az network vnet create \
  --resource-group "$RG" \
  --name "$VNET" \
  --address-prefix 10.10.0.0/16 \
  --subnet-name "$SUBNET" \
  --subnet-prefix 10.10.1.0/24

echo "Creating Azure VM and OS Disk..."

az vm create \
  --resource-group "$RG" \
  --name "$VM" \
  --location "$LOCATION" \
  --image Ubuntu2204 \
  --size "$VM_SIZE" \
  --vnet-name "$VNET" \
  --subnet "$SUBNET" \
  --admin-username "$ADMIN_USER" \
  --ssh-key-values "$SSH_PUBLIC_KEY" \
  --os-disk-name "$OS_DISK" \
  --os-disk-size-gb 30 \
  --storage-sku StandardSSD_LRS \
  --public-ip-sku Standard \
  --output json

echo "Waiting for VM provisioning..."

az vm wait \
  --resource-group "$RG" \
  --name "$VM" \
  --created

echo "VM creation completed successfully."
VM_CREATED=true

# Wait 30 seconds after creation
sleep 30


echo "Sending VM creation notification..."

export MAIL_SUBJECT="Azure VM Created"
export MAIL_BODY="Azure VM $VM was successfully created in $LOCATION. Resource Group: $RG. Notification sent after 30 seconds."

python3 notify.py || echo "WARNING: VM creation email failed. Continuing..."

echo "Deallocating VM..."

if az vm deallocate \
  --resource-group "$RG" \
  --name "$VM"; then

    echo "VM deallocation completed."
    VM_CREATED=false

    export MAIL_SUBJECT="Azure VM Deallocated"
    export MAIL_BODY="Azure VM $VM has been successfully deallocated. Resource Group: $RG."

    python3 notify.py || echo "WARNING: VM deallocation email failed."

else
    echo "ERROR: VM deallocation failed."
    exit 1
fi

echo "Automation completed."

