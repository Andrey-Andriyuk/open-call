#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRA_DIR="$(dirname "$SCRIPT_DIR")"

cd "$INFRA_DIR"

INSTANCE_ID=$(tofu output -raw instance_id 2>/dev/null)
REGION=$(tofu output -raw aws_region 2>/dev/null)

if [ -z "$INSTANCE_ID" ]; then
    echo "Error: Could not get instance ID. Run 'tofu apply' first."
    exit 1
fi

echo "Stopping Jitsi Meet server..."
aws ec2 stop-instances --instance-ids "$INSTANCE_ID" --region "$REGION" --profile my-aws-account > /dev/null

echo "Waiting for instance to stop..."
aws ec2 wait instance-stopped --instance-ids "$INSTANCE_ID" --region "$REGION" --profile my-aws-account

echo ""
echo "Jitsi Meet server stopped."
echo "Note: You're still being charged for EBS storage and Elastic IP (~\$5.70/month)"
