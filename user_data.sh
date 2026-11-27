#!/bin/bash
# Runs once at first boot (EC2 user data): installs Apache and deploys the demo website.
set -euxo pipefail

# ---- Install & start Apache ----
dnf update -y
dnf install -y httpd
systemctl enable --now httpd

# ---- Instance metadata (IMDSv2) for display on the page ----
TOKEN=$(curl -s -X PUT "http://169.254.169.254/latest/api/token" \
  -H "X-aws-ec2-metadata-token-ttl-seconds: 300")
INSTANCE_ID=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/instance-id)
AZ=$(curl -s -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/placement/availability-zone)

mkdir -p /var/www/html/css

# ---- Stylesheet ----
cat > /var/www/html/css/style.css <<'CSS'
* { box-sizing: border-box; margin: 0; padding: 0; }
body { font-family: 'Segoe UI', Arial, sans-serif; color: #1f2933; line-height: 1.6; }
header { background: #232f3e; color: #fff; padding: 16px 0; position: sticky; top: 0; }
nav { max-width: 1000px; margin: auto; display: flex; justify-content: space-between; align-items: center; padding: 0 20px; }
nav a { color: #fff; text-decoration: none; margin-left: 20px; }
nav a:hover { color: #ff9900; }
.logo { font-weight: 700; font-size: 1.3rem; color: #ff9900; }
.hero { background: linear-gradient(135deg, #232f3e, #37475a); color: #fff; text-align: center; padding: 100px 20px; }
.hero h1 { font-size: 2.6rem; margin-bottom: 12px; }
.btn { display: inline-block; margin-top: 24px; background: #ff9900; color: #111; padding: 12px 28px; border-radius: 6px; text-decoration: none; font-weight: 600; }
section { max-width: 1000px; margin: auto; padding: 60px 20px; }
h2 { margin-bottom: 24px; text-align: center; }
.cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(250px, 1fr)); gap: 24px; }
.card { background: #f4f6f8; padding: 24px; border-radius: 10px; box-shadow: 0 2px 6px rgba(0,0,0,.08); }
.card h3 { margin-bottom: 8px; color: #232f3e; }
.info { background: #eef3f8; text-align: center; padding: 30px 20px; max-width: 100%; }
form { max-width: 500px; margin: auto; display: grid; gap: 12px; }
input, textarea { padding: 10px; border: 1px solid #ccd; border-radius: 6px; font: inherit; }
button { background: #232f3e; color: #fff; border: 0; padding: 12px; border-radius: 6px; cursor: pointer; font-size: 1rem; }
button:hover { background: #ff9900; color: #111; }
footer { background: #232f3e; color: #ccd; text-align: center; padding: 20px; }
CSS

# ---- Home page ----
cat > /var/www/html/index.html <<HTML
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>My AWS Website</title>
  <link rel="stylesheet" href="css/style.css">
</head>
<body>
  <header>
    <nav>
      <span class="logo">&#9729; CloudSite</span>
      <div>
        <a href="#home">Home</a>
        <a href="#services">Services</a>
        <a href="#about">About</a>
        <a href="#contact">Contact</a>
      </div>
    </nav>
  </header>

  <div class="hero" id="home">
    <h1>Hosted on AWS</h1>
    <p>Amazon Linux 2023 &bull; Apache HTTPD &bull; Fully automated</p>
    <a class="btn" href="#services">Explore</a>
  </div>

  <section id="services">
    <h2>Our Services</h2>
    <div class="cards">
      <div class="card"><h3>Cloud Hosting</h3><p>Reliable EC2-based hosting inside your own VPC.</p></div>
      <div class="card"><h3>Infrastructure as Code</h3><p>Repeatable, version-controlled deployments.</p></div>
      <div class="card"><h3>Monitoring</h3><p>Health checks and observability with CloudWatch.</p></div>
    </div>
  </section>

  <div class="info">
    <strong>Served from instance:</strong> $INSTANCE_ID &nbsp;|&nbsp; <strong>AZ:</strong> $AZ
  </div>

  <section id="about">
    <h2>About</h2>
    <p style="text-align:center">This website was provisioned automatically through EC2 user data. Destroy and recreate it any time with a single command.</p>
  </section>

  <section id="contact">
    <h2>Contact</h2>
    <form onsubmit="alert('Thanks! (demo form)'); return false;">
      <input type="text" placeholder="Your name" required>
      <input type="email" placeholder="Your email" required>
      <textarea rows="4" placeholder="Message" required></textarea>
      <button type="submit">Send</button>
    </form>
  </section>

  <footer>&copy; 2026 CloudSite &mdash; Hosted on AWS EC2</footer>
</body>
</html>
HTML

# ---- 404 page & health check ----
echo '<h1 style="text-align:center;margin-top:20vh">404 - Page not found</h1>' > /var/www/html/404.html
echo 'OK' > /var/www/html/health.html
echo 'ErrorDocument 404 /404.html' > /etc/httpd/conf.d/custom-404.conf

chown -R apache:apache /var/www/html
systemctl restart httpd
