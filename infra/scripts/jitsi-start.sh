#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRA_DIR="$(dirname "$SCRIPT_DIR")"

cd "$INFRA_DIR"

INSTANCE_ID=$(tofu output -raw instance_id 2>/dev/null)
REGION=$(tofu output -raw aws_region 2>/dev/null)
JITSI_URL=$(tofu output -raw jitsi_url 2>/dev/null)

if [ -z "$INSTANCE_ID" ]; then
    echo "Error: Could not get instance ID. Run 'tofu apply' first."
    exit 1
fi

echo "Starting Jitsi Meet server..."
aws ec2 start-instances --instance-ids "$INSTANCE_ID" --region "$REGION" --profile my-aws-account > /dev/null

echo "Waiting for instance to be running..."
aws ec2 wait instance-running --instance-ids "$INSTANCE_ID" --region "$REGION" --profile my-aws-account

echo "Waiting for status checks to pass..."
aws ec2 wait instance-status-ok --instance-ids "$INSTANCE_ID" --region "$REGION" --profile my-aws-account

echo ""
echo "Jitsi Meet is ready!"
echo "URL: $JITSI_URL"
