#!/bin/bash
set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRA_DIR="$(dirname "$SCRIPT_DIR")"

cd "$INFRA_DIR"

INSTANCE_ID=$(tofu output -raw instance_id 2>/dev/null)
REGION=$(tofu output -raw aws_region 2>/dev/null)
JITSI_URL=$(tofu output -raw jitsi_url 2>/dev/null)
PUBLIC_IP=$(tofu output -raw jitsi_public_ip 2>/dev/null)

if [ -z "$INSTANCE_ID" ]; then
    echo "Error: Could not get instance ID. Run 'tofu apply' first."
    exit 1
fi

STATE=$(aws ec2 describe-instances \
    --instance-ids "$INSTANCE_ID" \
    --region "$REGION" \
    --profile my-aws-account \
    --query 'Reservations[0].Instances[0].State.Name' \
    --output text)

echo "Jitsi Meet Server Status"
echo "========================"
echo "Instance ID: $INSTANCE_ID"
echo "State:       $STATE"
echo "Public IP:   $PUBLIC_IP"
echo "URL:         $JITSI_URL"
echo ""

if [ "$STATE" = "running" ]; then
    echo "Server is RUNNING"
    # Check if web server responds
    if curl -s --max-time 5 -o /dev/null -w "%{http_code}" "$JITSI_URL" | grep -q "200"; then
        echo "Web server: OK"
    else
        echo "Web server: Not responding (may still be starting)"
    fi
else
    echo "Server is $STATE"
fi
