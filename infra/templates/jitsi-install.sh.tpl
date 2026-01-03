#!/bin/bash
set -e

# Variables from Terraform
JITSI_HOSTNAME="${jitsi_hostname}"
TURN_HOSTNAME="${turn_hostname}"
ADMIN_EMAIL="${admin_email}"
TURN_SECRET=$(openssl rand -hex 16)

# Log file for debugging
exec > >(tee /var/log/jitsi-install.log) 2>&1
echo "Starting Jitsi Meet installation at $(date)"

# Wait for cloud-init to complete
cloud-init status --wait

# Update system
apt-get update
apt-get upgrade -y

# Set hostname
hostnamectl set-hostname "$JITSI_HOSTNAME"
echo "127.0.0.1 $JITSI_HOSTNAME" >> /etc/hosts

# Install required packages
apt-get install -y apt-transport-https curl gnupg2 nginx-full

# Add Jitsi repository
curl -sL https://download.jitsi.org/jitsi-key.gpg.key | gpg --dearmor -o /usr/share/keyrings/jitsi-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/jitsi-keyring.gpg] https://download.jitsi.org stable/" > /etc/apt/sources.list.d/jitsi-stable.list

apt-get update

# Pre-configure Jitsi installation
echo "jitsi-videobridge2 jitsi-videobridge/jvb-hostname string $JITSI_HOSTNAME" | debconf-set-selections
echo "jitsi-meet-web-config jitsi-meet/cert-choice select Generate a new self-signed certificate (You will later get a Let's Encrypt certificate)" | debconf-set-selections

# Install Jitsi Meet
DEBIAN_FRONTEND=noninteractive apt-get install -y jitsi-meet

# Install Let's Encrypt certificate
echo "$ADMIN_EMAIL" | /usr/share/jitsi-meet/scripts/install-letsencrypt-cert.sh

# Install Coturn
apt-get install -y coturn

# Enable Coturn service
sed -i 's/#TURNSERVER_ENABLED=1/TURNSERVER_ENABLED=1/' /etc/default/coturn

# Configure Coturn
cat > /etc/turnserver.conf << EOF
# Coturn configuration for Jitsi Meet
listening-port=3478
tls-listening-port=5349
listening-ip=0.0.0.0
relay-ip=$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4)
external-ip=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)

min-port=10000
max-port=20000

fingerprint
lt-cred-mech
use-auth-secret
static-auth-secret=$TURN_SECRET

realm=$TURN_HOSTNAME
server-name=$TURN_HOSTNAME

cert=/etc/letsencrypt/live/$JITSI_HOSTNAME/fullchain.pem
pkey=/etc/letsencrypt/live/$JITSI_HOSTNAME/privkey.pem

# Security settings
no-multicast-peers
no-cli
no-loopback-peers
no-tcp-relay

# Logging
log-file=/var/log/turnserver.log
verbose
EOF

# Restart Coturn
systemctl restart coturn
systemctl enable coturn

# Configure Jitsi to use TURN server
cat >> /etc/jitsi/meet/$JITSI_HOSTNAME-config.js << EOF

// TURN server configuration
config.p2p.stunServers = [
    { urls: 'stun:$TURN_HOSTNAME:3478' }
];
config.p2p.useStunTurn = true;
EOF

# Configure Prosody for TURN
cat >> /etc/prosody/conf.avail/$JITSI_HOSTNAME.cfg.lua << EOF

-- TURN server configuration
turncredentials_secret = "$TURN_SECRET";
turncredentials_port = 3478;
turncredentials_ttl = 86400;
turncredentials = {
    { type = "stun", host = "$TURN_HOSTNAME", port = "3478" },
    { type = "turn", host = "$TURN_HOSTNAME", port = "3478", transport = "udp" },
    { type = "turns", host = "$TURN_HOSTNAME", port = "5349", transport = "tcp" }
};
EOF

# Add mod_turncredentials to Prosody modules
sed -i '/modules_enabled = {/a\        "turncredentials";' /etc/prosody/conf.avail/$JITSI_HOSTNAME.cfg.lua

# Create mod_auto_accept_focus for client_proxy component to work correctly
# This module auto-accepts presence subscriptions from the focus component
# and forwards focus user presence to the client_proxy
cat > /usr/share/jitsi-meet/prosody-plugins/mod_auto_accept_focus.lua << 'LUAEOF'
-- Auto-accept presence subscriptions for the focus user
-- and forward presence to client_proxy component
-- Required for Prosody 13.x with Jitsi Meet

local jid_bare = require "util.jid".bare;
local jid_split = require "util.jid".split;
local st = require "util.stanza";

module:log("info", "Loading mod_auto_accept_focus on %s", module:get_host());

-- Hook incoming presence-subscribe stanzas (before they reach the user)
module:hook("presence/bare", function(event)
    local stanza = event.stanza;
    local ptype = stanza.attr.type;

    if ptype == "subscribe" then
        local from_jid = stanza.attr.from;
        local to_jid = stanza.attr.to;

        module:log("debug", "Got subscribe request from %s to %s", from_jid, to_jid);

        -- Auto-accept subscription from focus.* component
        if from_jid and from_jid:match("^focus%.") then
            module:log("info", "Auto-accepting presence subscription from %s", from_jid);

            -- Send subscribed response
            local subscribed = st.presence({
                to = from_jid,
                from = to_jid,
                type = "subscribed"
            });
            module:send(subscribed);

            return true; -- consume the original stanza
        end
    end
end, 200); -- very high priority to run before user receives it

-- When a user resource comes online, notify focus component
module:hook("resource-bind", function(event)
    local session = event.session;
    local user = session.username;
    local resource = session.resource;
    local host = module:get_host();
    local focus_component = "focus." .. host:gsub("^auth%.", "");

    if user == "focus" then
        module:log("info", "Focus user connected with resource: %s", resource);

        -- Send available presence to focus component
        local presence = st.presence({
            from = user .. "@" .. host .. "/" .. resource,
            to = focus_component
        });
        module:send(presence);
    end
end);

-- When focus goes offline, send unavailable to the component
module:hook("resource-unbind", function(event)
    local session = event.session;
    local host = module:get_host();
    local focus_component = "focus." .. host:gsub("^auth%.", "");

    if session.username == "focus" then
        module:log("info", "Focus user disconnected");
        local presence = st.presence({
            from = "focus@" .. host .. "/" .. (session.resource or "focus"),
            to = focus_component,
            type = "unavailable"
        });
        module:send(presence);
    end
end);

module:log("info", "mod_auto_accept_focus loaded successfully");
LUAEOF

# Add auto_accept_focus module to auth VirtualHost
sed -i '/VirtualHost "auth.'$JITSI_HOSTNAME'"/,/authentication = "internal_hashed"/ {
    /modules_enabled = {/,/}/ s/}/        "auto_accept_focus";\n    }/
}' /etc/prosody/conf.avail/$JITSI_HOSTNAME.cfg.lua

# Configure JVB for NAT
JVB_CONFIG="/etc/jitsi/videobridge/jvb.conf"
PUBLIC_IP=$(curl -s http://169.254.169.254/latest/meta-data/public-ipv4)
LOCAL_IP=$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4)

cat >> $JVB_CONFIG << EOF

ice4j {
  harvest {
    mapping {
      stun {
        addresses = [ "$TURN_HOSTNAME:3478" ]
      }
      static-mappings = [
        {
          local-address = "$LOCAL_IP"
          public-address = "$PUBLIC_IP"
        }
      ]
    }
  }
}
EOF

# Restart all services
systemctl restart prosody
systemctl restart jicofo
systemctl restart jitsi-videobridge2
systemctl restart nginx

echo "Jitsi Meet installation completed at $(date)"
echo "Access your Jitsi Meet instance at: https://$JITSI_HOSTNAME"
echo "TURN secret (save this): $TURN_SECRET"

# Save TURN secret for reference
echo "$TURN_SECRET" > /root/.turn_secret
chmod 600 /root/.turn_secret
