#!/bin/bash
# Runs once at first boot (EC2 user data): installs Apache, deploys the website
# from the website/ folder and starts a small service that publishes live server stats.
set -euxo pipefail

dnf update -y
dnf install -y httpd
systemctl enable --now httpd

mkdir -p /var/www/html/css /var/www/html/js

# ---- Website files (from the website/ folder of this repo) ----
cat > /var/www/html/index.html <<'EOF_INDEX'
${index_html}
EOF_INDEX

cat > /var/www/html/css/style.css <<'EOF_CSS'
${style_css}
EOF_CSS

cat > /var/www/html/js/app.js <<'EOF_JS'
${app_js}
EOF_JS

# ---- Instance details from the metadata service (IMDSv2), read once at boot ----
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
md() { curl -s -H "X-aws-ec2-metadata-token: $TOKEN" "http://169.254.169.254/latest/meta-data/$1"; }

cat > /var/www/html/info.json <<EOF_INFO
{"instance_id":"$(md instance-id)","instance_type":"$(md instance-type)","az":"$(md placement/availability-zone)","region":"$(md placement/region)","ami_id":"$(md ami-id)"}
EOF_INFO

# ---- Live server stats: refreshed every 5 seconds by a small systemd service ----
cat > /usr/local/bin/site-stats.sh <<'EOF_STATS'
#!/bin/bash
LOAD=$(cut -d' ' -f1 /proc/loadavg)
MEM=$(free | awk '/Mem:/ {printf "%.0f", $3/$2*100}')
DISK=$(df / | awk 'NR==2 {gsub("%","",$5); print $5}')
UP=$(cut -d. -f1 /proc/uptime)
CPUS=$(nproc)
printf '{"load":%s,"cpus":%s,"mem":%s,"disk":%s,"uptime":%s}\n' "$LOAD" "$CPUS" "$MEM" "$DISK" "$UP" > /var/www/html/stats.json.tmp
mv /var/www/html/stats.json.tmp /var/www/html/stats.json
EOF_STATS
chmod +x /usr/local/bin/site-stats.sh

cat > /etc/systemd/system/site-stats.service <<'EOF_UNIT'
[Unit]
Description=Publish live server stats for the website
After=network.target

[Service]
ExecStart=/bin/bash -c 'while true; do /usr/local/bin/site-stats.sh; sleep 5; done'
Restart=always

[Install]
WantedBy=multi-user.target
EOF_UNIT

systemctl daemon-reload
systemctl enable --now site-stats

# ---- Health check and 404 page ----
echo 'OK' > /var/www/html/health.html
echo '<h1 style="font-family:sans-serif;text-align:center;margin-top:20vh">404 - Page not found</h1>' > /var/www/html/404.html
echo 'ErrorDocument 404 /404.html' > /etc/httpd/conf.d/custom-404.conf

chown -R apache:apache /var/www/html
systemctl restart httpd
