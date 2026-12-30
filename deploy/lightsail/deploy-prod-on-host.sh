#!/usr/bin/env bash
# One-time bootstrap for the 10 production portal Nginx vhosts and Let's Encrypt TLS cert
# on the production Lightsail host (where backend.service listens on 127.0.0.1:8081).
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
web_root=/var/www/mana-portals-prod
acme_root=/var/www/letsencrypt
cert_name=mana-portals-prod
cert_dir=/etc/letsencrypt/live/$cert_name
available=/etc/nginx/sites-available
enabled=/etc/nginx/sites-enabled

hosts=(
  resident.manacommunityhub.com
  community-admin.manacommunityhub.com
  vendor.manacommunityhub.com
  sports.manacommunityhub.com
  health.manacommunityhub.com
  partners.manacommunityhub.com
  ops.manacommunityhub.com
  platform.manacommunityhub.com
  workforce.manacommunityhub.com
  education.manacommunityhub.com
)

for portal in resident community-admin vendor sports healthcare service-provider operations super-admin workforce education; do
  mkdir -p "$web_root/$portal/releases"
  chown -R www-data:www-data "$web_root/$portal"
done

mkdir -p "$acme_root"
install -m 0644 "$script_dir/mana-portals-prod-http.conf" "$available/mana-portals-prod-http"
ln -sfn "$available/mana-portals-prod-http" "$enabled/mana-portals-prod-http"
nginx -t && systemctl reload nginx

if [[ ! -s "$cert_dir/fullchain.pem" ]]; then
  domains=()
  for host in "${hosts[@]}"; do domains+=(-d "$host"); done
  certbot certonly --webroot -w "$acme_root" --cert-name "$cert_name" "${domains[@]}" \
    --non-interactive --deploy-hook "systemctl reload nginx"
fi

install -m 0644 "$script_dir/mana-portals-prod.conf" "$available/mana-portals-prod"
ln -sfn "$available/mana-portals-prod" "$enabled/mana-portals-prod"
nginx -t && systemctl reload nginx
echo "Production portal Nginx & TLS configured."
