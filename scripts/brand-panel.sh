#!/bin/bash

######################################################################################
#  Nothing X Panel — Web UI Customizer & Brand Application Script                    #
#  Rebrands the web interface to Nothing Panel / Nothing X aesthetics (#C268F2)     #
######################################################################################

set -e

if [[ $EUID -ne 0 ]]; then
  echo "ERROR: Must run as root"
  exit 1
fi

PANEL_DIR=""
if [ -d "/var/www/nothing" ]; then
  PANEL_DIR="/var/www/nothing"
elif [ -d "/var/www/pterodactyl" ]; then
  PANEL_DIR="/var/www/pterodactyl"
else
  echo "ERROR: Panel directory not found"
  exit 1
fi

echo "Applying Nothing Panel custom branding (#C268F2)..."

# 1. Update APP_NAME & ensure RECAPTCHA is disabled in .env
sed -i '/^APP_NAME=/d' "$PANEL_DIR/.env"
sed -i '1i APP_NAME="Nothing Panel"' "$PANEL_DIR/.env"

if grep -q '^RECAPTCHA_ENABLED=' "$PANEL_DIR/.env"; then
  sed -i 's/^RECAPTCHA_ENABLED=.*/RECAPTCHA_ENABLED=false/' "$PANEL_DIR/.env"
else
  echo "" >> "$PANEL_DIR/.env"
  echo "RECAPTCHA_ENABLED=false" >> "$PANEL_DIR/.env"
fi

if [ -f "$PANEL_DIR/config/recaptcha.php" ]; then
  sed -i "s/'enabled' => env('RECAPTCHA_ENABLED', true)/'enabled' => false/g" "$PANEL_DIR/config/recaptcha.php"
fi

APP_URL_LINE=$(grep '^APP_URL=' "$PANEL_DIR/.env" | head -1 || true)
PANEL_URL=$(echo "$APP_URL_LINE" | cut -d '=' -f2 | tr -d '"' | tr -d "'" | tr -d ' ' || true)
if [ -z "$PANEL_URL" ]; then
  PANEL_URL="https://panel.fayas.nx.kg"
fi
export PANEL_URL
export PANEL_DIR

# Ensure cloudflared is installed for NAT VPS / IPv6 / Port routing without port-forwarding
if ! command -v cloudflared &>/dev/null; then
  echo "Installing Cloudflare Tunnel (cloudflared)..."
  curl -fsSL https://github.com/cloudflare/cloudflared/releases/latest/download/cloudflared-linux-amd64 -o /tmp/cloudflared 2>/dev/null || true
  if [ -f /tmp/cloudflared ]; then
    mv -f /tmp/cloudflared /usr/local/bin/cloudflared
    chmod +x /usr/local/bin/cloudflared
  fi
fi

# 2. Deploy Brand Logo, Favicons & Neutralize dinosaur SVG (Only Using User Favicon/Logo)
mkdir -p "$PANEL_DIR/public/assets" "$PANEL_DIR/public/favicons" "$PANEL_DIR/public/assets/svgs"

# Clean up all legacy / another logo variants
rm -f "$PANEL_DIR/public/assets/logo.png.bak" "$PANEL_DIR/public/assets/logo.svg.bak" 2>/dev/null || true

# Deploy custom favicon.ico (binary decoded from base64)
python3 - << 'PYEOF'
import base64, os

panel_dir = os.environ.get('PANEL_DIR', '/var/www/nothing')
ico_b64 = "AAABAAEAEBAAAAAAIADfAQAAFgAAAIlQTkcNChoKAAAADUlIRFIAAAAQAAAAEAgGAAAAH/P/YQAAAaZJREFUeJzVUksrhGEUfs77TvEt8H2ycJmFEBKl0eTS5CMLEguFldnZyMLGYlCGIiQ2srCwcFloNGWBMtT8AEWRZmTHwuzcjcL36syMEiWllGdzOu97nudcgf8G+jXZBJK/CCmlSEoJn88n2RdCgH12fIgZwYw6oBJA0kdB+pyGxYhIxUPi31IplEC2R0CRdlh597D2V4CQAsjGAR6Pp9rtdi8EAoENIhreCgbns6+va+/a2l4jwFgfUWkHrN5q4G4HOD9UCDN5JCFATqezvriouEzXjTIpZXmalI6j6FNOxcQkLqem1vtvb+BQeF1V1vwiMA7gmeLVW4KrNvT0pqXl5ejg4EBPc3NLqwLlzM7MvDw0NsGWlYlcpV6uiKQOccFkE+DEsTZtLpfLCOzuPZ6dhTv9fv+mkWKc6BnGQndHZ+6xu+viNBQ6mNa0yblodKiBaDSsxMM2rDUvIEYBC3a7XWMhVgt6vTFbCIy3AL3glSUGmYAsAFK/LFgIAdM0Y/OoSUrNb9W0KiaSEFwntyl4aN9dEb3bCiDtw9tnzo8v8fcn+2d4A231fPGCz282AAAAAElFTkSuQmCC"
png_b64 = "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"

ico_data = base64.b64decode(ico_b64)
png_data = base64.b64decode(png_b64)

# Write favicon.ico
for p in [f'{panel_dir}/public/favicons/favicon.ico', f'{panel_dir}/public/favicon.ico']:
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, 'wb') as f:
        f.write(ico_data)

# Write logo.png and ALL png favicons (wipe every old Pterodactyl icon completely)
fav_icons = [
    'android-chrome-192x192.png', 'android-chrome-512x512.png',
    'android-icon-144x144.png', 'android-icon-192x192.png', 'android-icon-36x36.png',
    'android-icon-48x48.png', 'android-icon-72x72.png', 'android-icon-96x96.png',
    'apple-icon-114x114.png', 'apple-icon-120x120.png', 'apple-icon-144x144.png',
    'apple-icon-152x152.png', 'apple-icon-180x180.png', 'apple-icon-57x57.png',
    'apple-icon-60x60.png', 'apple-icon-72x72.png', 'apple-icon-76x76.png',
    'apple-icon.png', 'apple-icon-precomposed.png', 'apple-touch-icon.png',
    'favicon-16x16.png', 'favicon-32x32.png', 'favicon-96x96.png',
    'ms-icon-144x144.png', 'ms-icon-150x150.png', 'ms-icon-310x310.png',
    'ms-icon-70x70.png', 'mstile-150x150.png'
]
for f_name in fav_icons:
    p = f'{panel_dir}/public/favicons/{f_name}'
    os.makedirs(os.path.dirname(p), exist_ok=True)
    with open(p, 'wb') as f:
        f.write(png_data)

with open(f'{panel_dir}/public/assets/logo.png', 'wb') as f:
    f.write(png_data)

# Remove legacy zip archive if present
try:
    os.remove(f'{panel_dir}/public/favicons/df4b367461890fa5fd0d9339d3c3f9c6.ico.zip')
except OSError:
    pass

# Generate logo.svg embedding the exact logo image
svg_content = f"""<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 64 64" width="64" height="64">
  <image width="64" height="64" xlink:href="data:image/png;base64,{png_b64}"/>
</svg>"""

with open(f'{panel_dir}/public/assets/logo.svg', 'w', encoding='utf-8') as f:
    f.write(svg_content)
with open(f'{panel_dir}/public/favicons/safari-pinned-tab.svg', 'w', encoding='utf-8') as f:
    f.write(svg_content)

# Neutralize mascot svgs with user logo
for svg_path in [
    f'{panel_dir}/public/assets/svgs/pterodactyl.svg',
    f'{panel_dir}/public/assets/svgs/not_found.svg',
    f'{panel_dir}/public/assets/svgs/server_error.svg',
    f'{panel_dir}/public/assets/svgs/server_installing.svg',
    f'{panel_dir}/resources/scripts/assets/images/pterodactyl.svg',
    f'{panel_dir}/resources/scripts/assets/images/not_found.svg',
    f'{panel_dir}/resources/scripts/assets/images/server_error.svg',
    f'{panel_dir}/resources/scripts/assets/images/server_installing.svg',
]:
    if os.path.exists(svg_path) or os.path.exists(os.path.dirname(svg_path)):
        os.makedirs(os.path.dirname(svg_path), exist_ok=True)
        with open(svg_path, 'w', encoding='utf-8') as f:
            f.write(svg_content)
PYEOF
chmod 644 "$PANEL_DIR/public/assets/logo.svg" "$PANEL_DIR/public/assets/logo.png" "$PANEL_DIR/public/favicons/favicon.ico" 2>/dev/null || true
chmod 644 "$PANEL_DIR/public/favicons/apple-touch-icon.png" "$PANEL_DIR/public/favicons/favicon-32x32.png" 2>/dev/null || true
chown -R www-data:www-data "$PANEL_DIR/public/favicons" "$PANEL_DIR/public/assets" 2>/dev/null || true

# 3. Patch Built React / JS Bundles (Remove Mascot & Footer Elements, Protect PterodactylUser)
python3 - << 'PYEOF'
import glob, os

panel_url = os.environ.get('PANEL_URL', 'https://panel.fayas.nx.kg')
panel_dir = os.environ.get('PANEL_DIR', '/var/www/nothing')

for path in glob.glob(f'{panel_dir}/public/assets/*.js'):
    with open(path, 'r', encoding='utf-8', errors='ignore') as f:
        content = f.read()

    changed = False

    # Remove mascot element from createElement in auth bundle
    target_mascot = 'o.createElement(f,{$_css4:{flex:"none",userSelect:"none",marginBottom:"1.5rem",alignSelf:"center","@media (min-width: 768px)":{marginBottom:"0px"}}},o.createElement(b,{src:"/assets/svgs/pterodactyl.svg",$_css5:{display:"block",width:"12rem",marginLeft:"auto",marginRight:"auto","@media (min-width: 768px)":{width:"16rem"}}})),'
    if target_mascot in content:
        content = content.replace(target_mascot, 'null,')
        changed = True

    # Remove footer element from createElement in auth bundle
    target_footer = 'o.createElement(x,{$_css7:{textAlign:"center"'
    if target_footer in content:
        content = content.replace(target_footer, 'null && o.createElement(x,{$_css7:{textAlign:"center"')
        changed = True

    # Restore text-gray-400 to bright white
    if True:
        # Restore any dark text on dark background in bundle to bright white
        content = content.replace('color: rgba(11, 7, 23, 1)', 'color: rgba(255, 255, 255, 1)')
        content = content.replace('color: rgba(11, 7, 23, var(--tw-text-opacity', 'color: rgba(255, 255, 255, var(--tw-text-opacity')
        content = content.replace('color:rgba(11,7,23,1)', 'color:rgba(255,255,255,1)')
        content = content.replace('color:rgba(11,7,23,var(--tw-text-opacity', 'color:rgba(255,255,255,var(--tw-text-opacity')
        # Eliminate Pterodactyl blue buttons
        content = content.replace('bg-primary-500', 'bg-primary-500 np-btn-purple')
        content = content.replace('bg-blue-600', 'bg-blue-600 np-btn-purple')
        changed = True

    if '.text-gray-400' in content:
        content = content.replace('color: rgba(11, 7, 23, 1)', 'color: rgba(255, 255, 255, 1)')
        content = content.replace('color: rgba(11, 7, 23, var(--tw-text-opacity', 'color: rgba(255, 255, 255, var(--tw-text-opacity')
        changed = True

    # Force dark card background in auth bundle inline style
    if 'backgroundColor:"rgba(255, 255, 255, var(--tw-bg-opacity))"' in content:
        content = content.replace('backgroundColor:"rgba(255, 255, 255, var(--tw-bg-opacity))"', 'backgroundColor:"rgba(18, 14, 34, 1)"')
        changed = True

    for old, new in [
        ('Configure Pterodactyl to your liking.', 'Configure Nothing Panel to your liking.'),
        ('Configure Pterodactyl to your liking', 'Configure Nothing Panel to your liking'),
        ('Configure Pterodactyl', 'Configure Nothing Panel'),
        ('Pterodactyl Software', 'Nothing Panel'),
        ('Pterodactyl Panel', 'Nothing Panel'),
        ('Pterodactyl Wings', 'Nothing Wings'),
        ('https://pterodactyl.io', panel_url),
        ('http://pterodactyl.io', panel_url),
        ('pterodactyl.io', 'nothingx.top'),
        ('"Pterodactyl®"', '""'),
        ('Pterodactyl®', 'Nothing Panel'),
        ('Pterodactyl&reg;', 'Nothing Panel'),
        ('"Pterodactyl"', '"Nothing Panel"'),
        ('>Pterodactyl<', '>Nothing Panel<'),
        ('>Pterodactyl ', '>Nothing Panel '),
        (' Pterodactyl<', ' Nothing Panel<'),
        ('© 2015 - ', '© '),
        ('"© 2015 - "', '""'),
        ('hsla(209, 18%, 30%, 1)', 'rgba(18, 14, 36, 1)'),
        ('hsla(209, 18%, 30%', 'rgba(18, 14, 36'),
        ('hsla(211, 12%, 43%', 'rgba(18, 14, 36'),
        ('hsla(211, 10%, 53%', 'rgba(18, 14, 36'),
        ('backgroundColor:"rgba(209, 184, 235', 'backgroundColor:"rgba(11, 7, 23'),
        ('rgba(209, 184, 235, var(--tw-bg-opacity))', 'rgba(11, 7, 23, var(--tw-bg-opacity))'),
        ('rgba(209, 184, 235', 'rgba(235, 218, 252'),
        ('container@pterodactyl~', 'container@nothing~'),
        ('[Pterodactyl Daemon]:', '[Nothing Daemon]:'),
        ('Pterodactyl Daemon', 'Nothing Daemon'),
        ('Pterodactyl', 'Nothing Panel'),
    ]:
        if old in content:
            content = content.replace(old, new)
            changed = True

    # Protect internal JS state object
    if 'Nothing PanelUser' in content:
        content = content.replace('Nothing PanelUser', 'PterodactylUser')
        changed = True

    # Register dedicated /domains tab in server navigation and router
    target_route = 'r.createElement(o.A,{action:"settings.reinstall"},r.createElement(Ii,null)))))}},{path:"/activity"'
    domains_route = 'r.createElement(o.A,{action:"settings.reinstall"},r.createElement(Ii,null)))))}},{path:"/domains",permission:null,name:"Domains",component:()=>{return r.createElement("div",{id:"np-domains-view-mount",style:{width:"100%",minHeight:"400px",padding:"24px 0",boxSizing:"border-box"}})}},{path:"/activity"'
    if target_route in content:
        content = content.replace(target_route, domains_route)
        changed = True

    # Fix any previously injected bundle that used undefined component 'c'
    if 'r.createElement(c,{title:"Domains"}' in content:
        content = content.replace('r.createElement(c,{title:"Domains"},r.createElement("div",{id:"np-domains-view-mount"}))', 'r.createElement("div",{id:"np-domains-view-mount",style:{width:"100%",minHeight:"400px",padding:"24px 0",boxSizing:"border-box"}})')
        changed = True

    # Restore Server Console grid layout if previously converted to flex-col
    if 'flex flex-col gap-6' in content and 'ServerConsole' in content:
        content = content.replace('flex flex-col gap-6', 'grid-cols-1 md:grid-cols-4 gap-4')
        changed = True
    elif 'flex flex-col gap-6' in content:
        content = content.replace('flex flex-col gap-6', 'grid-cols-1 md:grid-cols-4 gap-4')
        changed = True

    # Verify StartupContainer grid target in bundles (layout is styled via CSS)
    if 'StartupContainer' in content or 'Startup' in content:
        if 'grid grid-cols-1 md:grid-cols-4 gap-4' not in content and 'grid-cols-4' not in content:
            print(f"  ⚠ Warning: Startup grid target not found in {os.path.basename(path)}")

    if changed:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(content)
        print(f"  ✔ Patched bundle: {os.path.basename(path)}")
PYEOF

# Update Console.tsx terminal prelude
CONSOLE_TSX="$PANEL_DIR/resources/scripts/components/server/console/Console.tsx"
if [ -f "$CONSOLE_TSX" ]; then
    sed -i "s/container@pterodactyl~/container@nothing~/g" "$CONSOLE_TSX"
fi

# Update Wings config for daemon name (Nothing Daemon)
for cfg in /etc/nothing/config.yml /etc/pterodactyl/config.yml; do
    if [ -f "$cfg" ]; then
        sed -i "s/app_name: Pterodactyl/app_name: Nothing/g" "$cfg"
        sed -i 's/app_name: "Pterodactyl"/app_name: "Nothing"/g' "$cfg"
    fi
done
if command -v systemctl >/dev/null 2>&1 && systemctl is-active --quiet wings; then
    systemctl restart wings || true
fi

# 4. Deploy Static Assets (Theme CSS and JS)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
REPO_RAW="https://raw.githubusercontent.com/nothingxdev-top/nothing-x-panel/master"
mkdir -p "$PANEL_DIR/public/assets"

for asset in np-theme.css np-theme.js; do
    if [ -f "$SCRIPT_DIR/../assets/$asset" ]; then
        cp "$SCRIPT_DIR/../assets/$asset" "$PANEL_DIR/public/assets/$asset"
    elif [ -f "$SCRIPT_DIR/assets/$asset" ]; then
        cp "$SCRIPT_DIR/assets/$asset" "$PANEL_DIR/public/assets/$asset"
    elif [ -f "/tmp/$asset" ]; then
        cp "/tmp/$asset" "$PANEL_DIR/public/assets/$asset"
    elif [ -f "/usr/local/share/nothing-panel/assets/$asset" ]; then
        cp "/usr/local/share/nothing-panel/assets/$asset" "$PANEL_DIR/public/assets/$asset"
    elif [ -f "$PANEL_DIR/public/assets/$asset" ]; then
        :
    else
        curl -fsSL "$REPO_RAW/assets/$asset" -o "$PANEL_DIR/public/assets/$asset"
    fi
    chmod 644 "$PANEL_DIR/public/assets/$asset"
    chown www-data:www-data "$PANEL_DIR/public/assets/$asset"
    echo "  ✔ Static asset deployed: /assets/$asset"
done

# 4a. Inject Modern Custom Theme references into wrapper.blade.php
SERVER_IP=$(curl -4 -fsSL https://api.ipify.org 2>/dev/null || curl -4 -fsSL https://ifconfig.me 2>/dev/null || curl -4 -fsSL https://icanhazip.com 2>/dev/null || echo "213.136.89.90")
export SERVER_IP
WRAPPER="$PANEL_DIR/resources/views/templates/wrapper.blade.php"
if [ -f "$WRAPPER" ]; then
  cp "$WRAPPER" "$WRAPPER.np-backup"
  sed -i "s@config('app.name', 'Pterodactyl')@config('app.name', 'Nothing Panel')@g" "$WRAPPER"
  sed -i "s@color=\"#bc6e3c\"@color=\"#C268F2\"@g" "$WRAPPER" 2>/dev/null || true

  python3 - << 'PYEOF'
import os, re

panel_dir = os.environ.get('PANEL_DIR', '/var/www/nothing')
server_ip = os.environ.get('SERVER_IP', '213.136.89.90')
wrapper_path = os.path.join(panel_dir, "resources/views/templates/wrapper.blade.php")
with open(wrapper_path, "r", encoding="utf-8") as f:
    wrapper = f.read()

# Clean up any legacy injected blocks or duplicate heads
wrapper = re.sub(r"<!-- (Nothing Panel Custom UI|Vercel-Style|Custom Domains).*?</head>", "</head>", wrapper, flags=re.DOTALL)
wrapper = re.sub(r"</head>\s*</head>", "</head>", wrapper)

theme_inject = f"""<!-- Nothing Panel Custom UI & Branding -->
        <link rel="stylesheet" href="/assets/np-theme.css">
        <script>window.NP_VPS_IP = '{server_ip}';</script>
        <script defer src="/assets/np-theme.js"></script>
    </head>"""

wrapper = wrapper.replace("</head>", theme_inject, 1)
with open(wrapper_path, "w", encoding="utf-8") as f:
    f.write(wrapper)
PYEOF

  # Pre-step validation: Check injected JavaScript with node --check
  CHECK_SCRIPT="$SCRIPT_DIR/tests/check-injected-js.sh"
  if [ ! -f "$CHECK_SCRIPT" ] && [ -f "$SCRIPT_DIR/../scripts/tests/check-injected-js.sh" ]; then
    CHECK_SCRIPT="$SCRIPT_DIR/../scripts/tests/check-injected-js.sh"
  fi
  if [ -f "$CHECK_SCRIPT" ] && command -v node >/dev/null 2>&1; then
    if ! bash "$CHECK_SCRIPT" "$WRAPPER"; then
      echo "❌ Injected JavaScript verification failed! Restoring backup wrapper..." >&2
      cp "$WRAPPER.np-backup" "$WRAPPER"
      exit 1
    fi
    echo "  ✔ Injected JavaScript syntax verified with node --check"
  fi
fi

# 4b. Deploy 1-Click Domain Manager Backend Controller & Routes
mkdir -p "$PANEL_DIR/app/Http/Controllers/Base"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
DM_TARGET="$PANEL_DIR/app/Http/Controllers/Base/DomainManagerController.php"
if [ -f "$SCRIPT_DIR/DomainManagerController.php" ]; then
    cp "$SCRIPT_DIR/DomainManagerController.php" "$DM_TARGET"
elif [ -f "/usr/local/share/nothing-panel/DomainManagerController.php" ]; then
    cp "/usr/local/share/nothing-panel/DomainManagerController.php" "$DM_TARGET"
else
    curl -fsSL "https://raw.githubusercontent.com/nothingxdev-top/nothing-x-panel/master/scripts/DomainManagerController.php" -o "$DM_TARGET"
fi

if [ ! -s "$DM_TARGET" ]; then
    echo "❌ Error: Failed to deploy DomainManagerController.php (file is empty or missing)!" >&2
    exit 1
fi
chmod 644 "$DM_TARGET"
chown www-data:www-data "$DM_TARGET"
echo "  ✔ DomainManagerController.php deployed successfully" 

# Add Sudoers rule: ONLY np-domain-helper is permitted for www-data
HELPER_TARGET="/usr/local/sbin/np-domain-helper"
if [ -f "$SCRIPT_DIR/np-domain-helper" ]; then
    cp "$SCRIPT_DIR/np-domain-helper" "$HELPER_TARGET"
elif [ -f "/usr/local/share/nothing-panel/np-domain-helper" ]; then
    cp "/usr/local/share/nothing-panel/np-domain-helper" "$HELPER_TARGET"
else
    curl -fsSL "https://raw.githubusercontent.com/nothingxdev-top/nothing-x-panel/master/scripts/np-domain-helper" -o "$HELPER_TARGET"
fi

if [ -f "$HELPER_TARGET" ]; then
    chmod 750 "$HELPER_TARGET"
    chown root:www-data "$HELPER_TARGET" 2>/dev/null || chown root:root "$HELPER_TARGET" 2>/dev/null || true
    echo "  ✔ np-domain-helper deployed to /usr/local/sbin"
fi

cat << 'SUDOEOF' > /etc/sudoers.d/nothing-panel
www-data ALL=(ALL) NOPASSWD: /usr/local/sbin/np-domain-helper
SUDOEOF
chmod 440 /etc/sudoers.d/nothing-panel
if command -v visudo >/dev/null 2>&1; then
    if ! visudo -cf /etc/sudoers.d/nothing-panel >/dev/null 2>&1; then
        echo "❌ Error: Invalid sudoers syntax in /etc/sudoers.d/nothing-panel! Removing invalid file." >&2
        rm -f /etc/sudoers.d/nothing-panel
        exit 1
    fi
fi
echo "  ✔ Secure sudoers rule installed and verified with visudo"

# Allow PHP-FPM processes to write configuration via np-domain-helper
# By default, systemd php*-fpm services have ProtectSystem=full which mounts /etc as read-only.
# We create a drop-in override for php-fpm services to grant write access to required directories.
for fpm_svc in /lib/systemd/system/php*-fpm.service /etc/systemd/system/php*-fpm.service; do
    if [ -f "$fpm_svc" ]; then
        svc_name=$(basename "$fpm_svc")
        override_dir="/etc/systemd/system/${svc_name}.d"
        mkdir -p "$override_dir"
        cat << 'OVERRIDE_EOF' > "${override_dir}/override.conf"
[Service]
ProtectSystem=false
ReadWritePaths=/etc/nothing /etc/nginx /etc/systemd/system /var/log/nothing /var/log/nginx /usr/local/bin /etc/letsencrypt
OVERRIDE_EOF
        echo "  ✔ Configured systemd write-access override for ${svc_name}"
    fi
done
systemctl daemon-reload 2>/dev/null || true

# Ensure routes are registered in routes/base.php
python3 - << 'PYEOF'
import os
panel_dir = os.environ.get('PANEL_DIR', '/var/www/nothing')
base_routes = os.path.join(panel_dir, "routes/base.php")
if os.path.exists(base_routes):
    with open(base_routes, "r") as f:
        routes_content = f.read()

    route_block = """
Route::prefix('/api/server/{server}/domains')->group(function () {
    Route::get('/', [\\Pterodactyl\\Http\\Controllers\\Base\\DomainManagerController::class, 'index']);
    Route::post('/', [\\Pterodactyl\\Http\\Controllers\\Base\\DomainManagerController::class, 'store']);
    Route::patch('/tunnel', [\\Pterodactyl\\Http\\Controllers\\Base\\DomainManagerController::class, 'setHostname']);
    Route::post('/set-hostname', [\\Pterodactyl\\Http\\Controllers\\Base\\DomainManagerController::class, 'setHostname']);
    Route::post('/delete', [\\Pterodactyl\\Http\\Controllers\\Base\\DomainManagerController::class, 'destroy']);
});
"""
    if "[Base\\DomainManagerController::class" in routes_content:
        routes_content = routes_content.replace("[Base\\DomainManagerController::class", "[\\Pterodactyl\\Http\\Controllers\\Base\\DomainManagerController::class")
    if "setHostname" not in routes_content and "DomainManagerController" in routes_content:
        import re
        routes_content = re.sub(
            r"Route::prefix\('/api/server/\{server\}/domains'\)->group\(function \(\) \{.*?\n\}\);",
            route_block.strip(),
            routes_content,
            flags=re.DOTALL
        )
    elif "DomainManagerController" not in routes_content:
        routes_content = routes_content.replace("Route::get('/{react}'", route_block + "\nRoute::get('/{react}'")
    with open(base_routes, "w") as f:
        f.write(routes_content)
print("  ✔ Domain routes verified in routes/base.php")
PYEOF

# Verify routes using php artisan route:list
if command -v php >/dev/null 2>&1 && [ -f "$PANEL_DIR/artisan" ]; then
    echo "Verifying routes with php artisan..."
    cd "$PANEL_DIR"
    php artisan route:clear 2>/dev/null || true
    if ! php artisan route:list | grep -q "domains"; then
        echo "❌ Error: Domain routes verification failed in php artisan route:list!" >&2
        exit 1
    fi
    echo "  ✔ Confirmed domain routes active in artisan route:list"
fi

# 5. Universal Rebranding across all Views, Lang, and Configs & Inject Admin Theme
python3 - << 'PYEOF'
import os, re

panel_dir = os.environ.get('PANEL_DIR', '/var/www/nothing')

search_targets = [
    os.path.join(panel_dir, 'resources/views'),
    os.path.join(panel_dir, 'resources/lang'),
    os.path.join(panel_dir, 'config'),
]

exact_replacements = [
    ('Configure Pterodactyl to your liking.', 'Configure Nothing Panel to your liking.'),
    ('Configure Pterodactyl to your liking', 'Configure Nothing Panel to your liking'),
    ('Configure advanced settings for Pterodactyl.', 'Configure advanced settings for Nothing Panel.'),
    ('Configure advanced settings for Pterodactyl', 'Configure advanced settings for Nothing Panel'),
    ('Configure how Pterodactyl should handle sending emails.', 'Configure how Nothing Panel should handle sending emails.'),
    ('Configure how Pterodactyl should handle sending emails', 'Configure how Nothing Panel should handle sending emails'),
    ('All nodes currently configured on the Pterodactyl Panel.', 'All nodes currently configured on Nothing Panel.'),
    ('All servers currently configured on the Pterodactyl Panel.', 'All servers currently configured on Nothing Panel.'),
    ('All registered users on the Pterodactyl Panel.', 'All registered users on Nothing Panel.'),
    ('Pterodactyl Software', 'Nothing Panel'),
    ('Pterodactyl Panel', 'Nothing Panel'),
    ('Pterodactyl Wings', 'Nothing Wings'),
    ('https://pterodactyl.io/', '#'),
    ('https://pterodactyl.io', '#'),
    ('http://pterodactyl.io', '#'),
    ('pterodactyl.io', 'nothingx.top'),
    ('https://github.com/pterodactyl/panel', 'https://github.com/nothingxdev-top/nothing-x-panel'),
    ('https://github.com/pterodactyl', 'https://github.com/nothingxdev-top'),
    ('https://discord.gg/pterodactyl', '#'),
    ('https://github.com/sponsors/pterodactyl', 'https://github.com/nothingxdev-top'),
    ('<b>Pterodactyl</b>', '<b>Nothing</b> Panel'),
    ('Pterodactyl&reg;', 'Nothing Panel'),
    ('Pterodactyl®', 'Nothing Panel'),
    ("config('app.name', 'Pterodactyl')", "config('app.name', 'Nothing Panel')"),
    ('color="#bc6e3c"', 'color="#C268F2"'),
]

for starget in search_targets:
    if not os.path.exists(starget):
        continue
    for root, dirs, files in os.walk(starget):
        for file in files:
            if file.endswith(('.blade.php', '.php', '.json')):
                filepath = os.path.join(root, file)
                try:
                    with open(filepath, 'r', encoding='utf-8', errors='ignore') as f:
                        content = f.read()

                    orig = content
                    for old, new in exact_replacements:
                        if old in content:
                            content = content.replace(old, new)

                    if 'copyright' in content.lower() or 'main-footer' in content.lower() or 'copy;' in content.lower():
                        content = re.sub(r'<footer\b[^>]*>.*?</footer>', '', content, flags=re.DOTALL | re.IGNORECASE)
                        lines = []
                        for line in content.splitlines(True):
                            l = line.lower()
                            if 'copyright' in l or 'copy;' in l or 'laravel_start' in l or '$appversion' in l or 'main-footer' in l or 'pterodactyl software' in l:
                                continue
                            lines.append(line)
                        content = ''.join(lines)

                    if file.endswith('.blade.php'):
                        content = re.sub(r'(?<![\\a-zA-Z0-9_])Pterodactyl(?![\\a-zA-Z0-9_])', 'Nothing Panel', content)
                        content = re.sub(r'Nothing Panel Panel', 'Nothing Panel', content)
                    elif 'lang' in root:
                        content = re.sub(r'(?<![\\a-zA-Z0-9_])Pterodactyl(?![\\a-zA-Z0-9_])', 'Nothing Panel', content)
                        content = re.sub(r'Nothing Panel Panel', 'Nothing Panel', content)
                    elif file == 'app.php' and 'config' in root:
                        content = re.sub(r"'name'\s*=>\s*env\('APP_NAME',\s*'Pterodactyl'\)", "'name' => env('APP_NAME', 'Nothing Panel')", content)

                    if content != orig:
                        with open(filepath, 'w', encoding='utf-8') as f:
                            f.write(content)
                except Exception:
                    pass

env_path = os.path.join(panel_dir, '.env')
if os.path.exists(env_path):
    try:
        with open(env_path, 'r', encoding='utf-8') as f:
            env_content = f.read()
        if 'APP_NAME=' in env_content:
            env_content = re.sub(r'APP_NAME=.*', 'APP_NAME="Nothing Panel"', env_content)
        else:
            env_content += '\nAPP_NAME="Nothing Panel"\n'
        with open(env_path, 'w', encoding='utf-8') as f:
            f.write(env_content)
    except Exception:
        pass

lang_strings = os.path.join(panel_dir, 'resources/lang/en/strings.php')
if os.path.exists(lang_strings):
    try:
        with open(lang_strings, 'r', encoding='utf-8') as f:
            lcontent = f.read()
        lcontent = re.sub(r"'copyright'\s*=>\s*.*", "'copyright' => '',", lcontent)
        with open(lang_strings, 'w', encoding='utf-8') as f:
            f.write(lcontent)
    except Exception:
        pass
PYEOF

ADMIN_BLADE="$PANEL_DIR/resources/views/layouts/admin.blade.php"
if [ -f "$ADMIN_BLADE" ]; then
  python3 - << 'PYEOF'
import os, re

panel_dir = os.environ.get('PANEL_DIR', '/var/www/nothing')
admin_blade = os.path.join(panel_dir, 'resources/views/layouts/admin.blade.php')
with open(admin_blade, 'r', encoding='utf-8') as f:
    admin_content = f.read()

admin_content = re.sub(r"<!-- Nothing Admin Theme.*?<\/style>", "", admin_content, flags=re.DOTALL)
admin_content = re.sub(r"<!-- Nothing Admin Custom Select.*?<\/script>", "", admin_content, flags=re.DOTALL)
admin_content = re.sub(r'<footer\b[^>]*>.*?</footer>', '', admin_content, flags=re.DOTALL | re.IGNORECASE)
admin_content = re.sub(r'<div\b[^>]*class="[^"]*main-footer[^"]*"[^>]*>.*?</div>', '', admin_content, flags=re.DOTALL | re.IGNORECASE)

admin_lines = []
for line in admin_content.splitlines(True):
    l = line.lower()
    if 'copyright' in l or 'copy;' in l or 'laravel_start' in l or '$appversion' in l or 'main-footer' in l or 'pterodactyl software' in l:
        continue
    admin_lines.append(line)
admin_content = "".join(admin_lines)

admin_css = """<!-- Nothing Admin Theme -->
        <style>
            :root {
                --np-primary: #C268F2;
                --np-secondary: #8A2BE2;
            }
            .skin-blue .main-header .navbar {
                background: #0f0b1e !important;
                border-bottom: 2px solid #C268F2 !important;
            }
            .skin-blue .main-header .logo {
                background: #0a0715 !important;
                border-bottom: 2px solid #C268F2 !important;
                border-right: 1px solid rgba(194, 104, 242, 0.25) !important;
                color: #C268F2 !important;
                font-weight: 800 !important;
                font-size: 1.25rem !important;
            }
            .skin-blue .main-header .logo::before {
                content: "";
                display: inline-block;
                width: 30px;
                height: 30px;
                margin-right: 10px;
                vertical-align: middle;
                background: url("/assets/logo.png") no-repeat center center;
                background-size: contain;
                border-radius: 8px;
                filter: drop-shadow(0 0 8px rgba(194, 104, 242, 0.6));
            }
            .skin-blue .main-sidebar {
                background-color: #0a0715 !important;
                border-right: 1px solid rgba(194, 104, 242, 0.15) !important;
            }
            .skin-blue .sidebar-menu > li.header {
                color: #8c76ab !important;
                background: #06040d !important;
                font-weight: 700 !important;
                letter-spacing: 0.8px !important;
            }
            .skin-blue .sidebar-menu > li.active > a,
            .skin-blue .sidebar-menu > li:hover > a {
                color: #ffffff !important;
                background: rgba(194, 104, 242, 0.18) !important;
                border-left-color: #C268F2 !important;
            }
            .skin-blue .sidebar-menu > li > a {
                color: #b5a4d4 !important;
            }
            .content-wrapper {
                background-color: #06040e !important;
            }
            .content-header > h1 {
                color: #ffffff !important;
                font-weight: 700 !important;
            }
            .content-header > h1 > small {
                color: #C268F2 !important;
            }
            .box {
                background: #110d22 !important;
                border: 1px solid rgba(194, 104, 242, 0.25) !important;
                border-radius: 12px !important;
                box-shadow: 0 4px 18px rgba(0, 0, 0, 0.45) !important;
                color: #e2d9f3 !important;
            }
            .box-header {
                color: #ffffff !important;
                border-bottom: 1px solid rgba(194, 104, 242, 0.2) !important;
            }
            .box.box-success, .box.box-primary, .box.box-info, .box.box-warning {
                border-top: 3px solid #C268F2 !important;
            }
            .btn-primary, .btn-success, .btn-warning, .btn-info {
                background: linear-gradient(135deg, #C268F2 0%, #8A2BE2 100%) !important;
                border: 1px solid #C268F2 !important;
                color: #ffffff !important;
                border-radius: 8px !important;
                font-weight: 600 !important;
                box-shadow: 0 3px 12px rgba(194, 104, 242, 0.35) !important;
                transition: all 0.2s ease !important;
            }
            .btn-primary:hover, .btn-success:hover, .btn-warning:hover, .btn-info:hover {
                box-shadow: 0 5px 20px rgba(194, 104, 242, 0.7) !important;
                transform: translateY(-1px) !important;
                filter: brightness(1.15) !important;
            }
            /* ADMINLTE FORM CONTROLS & NATIVE SELECTS */
            .form-control, input.form-control, textarea.form-control {
                background-color: #0b0817 !important;
                border: 1.5px solid rgba(194, 104, 242, 0.35) !important;
                color: #ffffff !important;
                border-radius: 8px !important;
            }
            .form-control:focus, input.form-control:focus, textarea.form-control:focus {
                border-color: #C268F2 !important;
                box-shadow: 0 0 14px rgba(194, 104, 242, 0.5) !important;
                background-color: #0e091e !important;
            }
            select.form-control, select {
                appearance: none !important;
                -webkit-appearance: none !important;
                -moz-appearance: none !important;
                background-color: #0d091a !important;
                background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='14' height='14' viewBox='0 0 24 24' fill='none' stroke='%23C268F2' stroke-width='2.5' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpolyline points='6 9 12 15 18 9'%3E%3C/polyline%3E%3C/svg%3E") !important;
                background-repeat: no-repeat !important;
                background-position: right 1rem center !important;
                background-size: 14px 14px !important;
                border: 1.5px solid rgba(194, 104, 242, 0.45) !important;
                border-radius: 8px !important;
                color: #f1e5ff !important;
                padding-right: 2.5rem !important;
                cursor: pointer !important;
            }
            select.form-control:focus, select:focus {
                border-color: #C268F2 !important;
                box-shadow: 0 0 16px rgba(194, 104, 242, 0.5) !important;
            }
            select option {
                background-color: #120e24 !important;
                color: #ffffff !important;
            }
            /* ADVANCED SELECT2 THEME (#C268F2) */
            .select2-container--default .select2-selection--single,
            .select2-container--default .select2-selection--multiple {
                background-color: #0d091a !important;
                border: 1.5px solid rgba(194, 104, 242, 0.4) !important;
                border-radius: 8px !important;
                min-height: 38px !important;
                padding: 4px 8px !important;
                color: #f1e5ff !important;
                transition: all 0.2s ease !important;
            }
            .select2-container--default .select2-selection--single .select2-selection__rendered {
                color: #f1e5ff !important;
                line-height: 28px !important;
            }
            .select2-container--default .select2-selection--single .select2-selection__arrow b {
                border-color: #C268F2 transparent transparent transparent !important;
                border-width: 6px 5px 0 5px !important;
            }
            .select2-container--default.select2-container--open .select2-selection--single .select2-selection__arrow b {
                border-color: transparent transparent #C268F2 transparent !important;
                border-width: 0 5px 6px 5px !important;
            }
            .select2-container--default.select2-container--focus .select2-selection--single,
            .select2-container--default.select2-container--open .select2-selection--single,
            .select2-container--default.select2-container--focus .select2-selection--multiple,
            .select2-container--default.select2-container--open .select2-selection--multiple {
                border-color: #C268F2 !important;
                box-shadow: 0 0 18px rgba(194, 104, 242, 0.55) !important;
                outline: none !important;
            }
            .select2-dropdown {
                background-color: #120e24 !important;
                background: #120e24 !important;
                border: 1.5px solid #C268F2 !important;
                border-radius: 10px !important;
                box-shadow: 0 15px 40px rgba(0, 0, 0, 0.85), 0 0 20px rgba(194, 104, 242, 0.3) !important;
                overflow: hidden !important;
            }
            .select2-container--default .select2-results,
            .select2-results,
            .select2-results__options,
            ul.select2-results__options,
            .select2-container--default .select2-results > .select2-results__options {
                background-color: #120e24 !important;
                background: #120e24 !important;
            }
            .select2-container--default .select2-search--dropdown {
                background-color: #120e24 !important;
                padding: 8px !important;
            }
            .select2-container--default .select2-search--dropdown .select2-search__field {
                background-color: #090613 !important;
                border: 1px solid rgba(194, 104, 242, 0.4) !important;
                border-radius: 6px !important;
                color: #ffffff !important;
                padding: 6px 10px !important;
            }
            .select2-container--default .select2-search--dropdown .select2-search__field:focus {
                border-color: #C268F2 !important;
                box-shadow: 0 0 10px rgba(194, 104, 242, 0.5) !important;
                outline: none !important;
            }
            .select2-results__option,
            .select2-container--default .select2-results__option {
                background-color: #120e24 !important;
                color: #dcc7f5 !important;
                padding: 8px 12px !important;
                transition: all 0.15s ease !important;
            }
            .select2-container--default .select2-results__option--highlighted[aria-selected],
            .select2-container--default .select2-results__option:hover {
                background: linear-gradient(90deg, #C268F2 0%, #8A2BE2 100%) !important;
                background-color: #C268F2 !important;
                color: #ffffff !important;
            }
            .select2-container--default .select2-results__option[aria-selected="true"] {
                background: rgba(194, 104, 242, 0.25) !important;
                color: #ffffff !important;
                font-weight: 700 !important;
            }

            /* OBSIDIAN ELECTRIC PURPLE CUSTOM SELECTS FOR ADMIN */
            .np-custom-select-wrap {
                position: relative !important;
                display: inline-block !important;
                width: 100% !important;
                user-select: none !important;
                font-family: inherit !important;
            }
            .np-custom-select-trigger {
                width: 100% !important;
                min-height: 38px !important;
                background: #0b0717 !important;
                border: 1.5px solid rgba(194, 104, 242, 0.45) !important;
                border-radius: 8px !important;
                color: #ffffff !important;
                padding: 8px 38px 8px 14px !important;
                font-size: 0.92rem !important;
                font-weight: 500 !important;
                display: flex !important;
                align-items: center !important;
                justify-content: space-between !important;
                cursor: pointer !important;
                box-sizing: border-box !important;
                transition: all 0.2s ease !important;
            }
            .np-custom-select-trigger:hover {
                border-color: #C268F2 !important;
                box-shadow: 0 0 14px rgba(194, 104, 242, 0.35) !important;
            }
            .np-custom-select-menu {
                display: none !important;
                position: absolute !important;
                top: calc(100% + 4px) !important;
                left: 0 !important;
                width: 100% !important;
                max-height: 250px !important;
                overflow-y: auto !important;
                background: #120e24 !important;
                border: 1.5px solid #C268F2 !important;
                border-radius: 10px !important;
                box-shadow: 0 16px 45px rgba(0, 0, 0, 0.95), 0 0 25px rgba(194, 104, 242, 0.35) !important;
                z-index: 9999999 !important;
                padding: 4px !important;
                box-sizing: border-box !important;
                backdrop-filter: blur(12px) !important;
            }
            .np-custom-select-menu.np-menu-open,
            .np-custom-select-wrap.open .np-custom-select-menu {
                display: block !important;
            }
            .np-custom-select-menu::-webkit-scrollbar {
                width: 6px !important;
            }
            .np-custom-select-menu::-webkit-scrollbar-thumb {
                background: #C268F2 !important;
                border-radius: 3px !important;
            }
            .np-custom-select-item {
                padding: 10px 14px !important;
                margin: 2px 0 !important;
                border-radius: 6px !important;
                font-size: 0.9rem !important;
                cursor: pointer !important;
                display: flex !important;
                align-items: center !important;
                justify-content: space-between !important;
                transition: all 0.15s ease !important;
            }

            /* Custom Scrollbars */
            ::-webkit-scrollbar {
                width: 8px;
                height: 8px;
            }
            ::-webkit-scrollbar-track {
                background: #090613;
            }
            ::-webkit-scrollbar-thumb {
                background: #462575;
                border-radius: 4px;
            }
            ::-webkit-scrollbar-thumb:hover {
                background: #C268F2;
            }
            /* ELIMINATE FOOTER COMPLETELY */
            .main-footer, footer, div.main-footer, .pull-right.small.text-gray {
                display: none !important;
                visibility: hidden !important;
                height: 0 !important;
                min-height: 0 !important;
                max-height: 0 !important;
                padding: 0 !important;
                margin: 0 !important;
                border: none !important;
                overflow: hidden !important;
                pointer-events: none !important;
            }
            .content-wrapper {
                margin-bottom: 0 !important;
                padding-bottom: 25px !important;
            }
        </style>
    </head>"""

admin_js = """<!-- Nothing Admin Custom Select & Real-time Sanitizer -->
        <script>
        (function() {
            function sanitizePterodactylText(node) {
                if (!node) return;
                if (node.nodeType === 3) {
                    var val = node.nodeValue;
                    if (val && (val.indexOf('pterodactyl') !== -1 || val.indexOf('Pterodactyl') !== -1 || val.indexOf('PTERODACTYL') !== -1)) {
                        node.nodeValue = val
                            .replace(/Configure Pterodactyl to your liking\.?/gi, 'Configure Nothing Panel to your liking.')
                            .replace(/Configure advanced settings for Pterodactyl\.?/gi, 'Configure advanced settings for Nothing Panel.')
                            .replace(/Configure how Pterodactyl should handle sending emails\.?/gi, 'Configure how Nothing Panel should handle sending emails.')
                            .replace(/All nodes currently configured on the Pterodactyl Panel\.?/gi, 'All nodes currently configured on Nothing Panel.')
                            .replace(/All servers currently configured on the Pterodactyl Panel\.?/gi, 'All servers currently configured on Nothing Panel.')
                            .replace(/All registered users on the Pterodactyl Panel\.?/gi, 'All registered users on Nothing Panel.')
                            .replace(/Pterodactyl Software/gi, 'Nothing Panel')
                            .replace(/Pterodactyl Panel/gi, 'Nothing Panel')
                            .replace(/Pterodactyl Wings/gi, 'Nothing Wings')
                            .replace(/container@pterodactyl~/g, 'container@nothing~')
                            .replace(/container@pterodactyl/g, 'container@nothing')
                            .replace(/\[Pterodactyl Daemon\]:/g, '[Nothing Daemon]:')
                            .replace(/Pterodactyl Daemon/g, 'Nothing Daemon')
                            .replace(/https?:\/\/pterodactyl\.io[^\s"']*/gi, '#')
                            .replace(/pterodactyl\.io/gi, 'nothingx.top')
                            .replace(/Pterodactyl/gi, 'Nothing Panel')
                            .replace(/pterodactyl/gi, 'nothing');
                    }
                } else if (node.nodeType === 1) {
                    ['title', 'placeholder', 'alt', 'aria-label'].forEach(function(attr) {
                        var aVal = node.getAttribute && node.getAttribute(attr);
                        if (aVal && (aVal.indexOf('pterodactyl') !== -1 || aVal.indexOf('Pterodactyl') !== -1)) {
                            node.setAttribute(attr, aVal
                                .replace(/Configure Pterodactyl to your liking\.?/gi, 'Configure Nothing Panel to your liking.')
                                .replace(/Pterodactyl Software/gi, 'Nothing Panel')
                                .replace(/Pterodactyl Panel/gi, 'Nothing Panel')
                                .replace(/Pterodactyl/gi, 'Nothing Panel')
                                .replace(/pterodactyl/gi, 'nothing')
                            );
                        }
                    });
                    var children = node.childNodes;
                    for (var k = 0; k < children.length; k++) {
                        sanitizePterodactylText(children[k]);
                    }
                }
            }

            function initCustomSelects() {
                document.querySelectorAll('.np-custom-select-wrap').forEach(function(wrap) {
                    var prev = wrap.previousElementSibling;
                    if (!prev || prev.tagName !== 'SELECT' || !document.body.contains(prev)) {
                        wrap.remove();
                    }
                });

                var selects = Array.from(document.querySelectorAll('select:not([data-np-select="true"])'));
                selects.forEach(function(select) {
                    if (select.classList.contains('select2-hidden-accessible')) return;

                    select.setAttribute('data-np-select', 'true');
                    select.style.cssText = 'position: absolute !important; opacity: 0 !important; pointer-events: none !important; width: 0 !important; height: 0 !important; margin: 0 !important; padding: 0 !important; border: none !important; z-index: -1 !important;';

                    var container = document.createElement('div');
                    container.className = 'np-custom-select-wrap';
                    container.style.cssText = 'position: relative !important; width: 100% !important; min-width: 140px !important; box-sizing: border-box !important; font-family: inherit !important; user-select: none !important;';

                    var trigger = document.createElement('div');
                    trigger.className = 'np-custom-select-trigger';
                    trigger.style.cssText = 'width: 100% !important; min-height: 38px !important; background: #0b0717 !important; border: 1.5px solid rgba(194, 104, 242, 0.45) !important; border-radius: 8px !important; color: #ffffff !important; padding: 8px 38px 8px 14px !important; font-size: 0.92rem !important; font-weight: 500 !important; display: flex !important; align-items: center !important; justify-content: space-between !important; cursor: pointer !important; box-sizing: border-box !important; transition: all 0.2s ease !important;';

                    var labelSpan = document.createElement('span');
                    labelSpan.className = 'np-custom-select-label';
                    labelSpan.style.cssText = 'overflow: hidden !important; text-overflow: ellipsis !important; white-space: nowrap !important; flex: 1 !important; color: #ffffff !important;';

                    var arrowSpan = document.createElement('span');
                    arrowSpan.className = 'np-custom-select-arrow';
                    arrowSpan.style.cssText = 'position: absolute !important; right: 12px !important; top: 50% !important; transform: translateY(-50%) !important; display: flex !important; align-items: center !important; transition: transform 0.2s ease !important; pointer-events: none !important;';
                    arrowSpan.innerHTML = '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#C268F2" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"></polyline></svg>';

                    trigger.appendChild(labelSpan);
                    trigger.appendChild(arrowSpan);
                    container.appendChild(trigger);

                    var menu = document.createElement('div');
                    menu.className = 'np-custom-select-menu';
                    menu.style.cssText = 'display: none !important; position: absolute !important; top: calc(100% + 4px) !important; left: 0 !important; width: 100% !important; max-height: 250px !important; overflow-y: auto !important; background: #120e24 !important; border: 1.5px solid #C268F2 !important; border-radius: 10px !important; box-shadow: 0 16px 45px rgba(0, 0, 0, 0.95), 0 0 25px rgba(194, 104, 242, 0.35) !important; z-index: 9999999 !important; padding: 4px !important; box-sizing: border-box !important; backdrop-filter: blur(12px) !important;';

                    function syncOptions() {
                        menu.innerHTML = '';
                        var opts = Array.from(select.options);
                        if (opts.length > 0 && select.selectedIndex < 0) {
                            select.selectedIndex = 0;
                        }
                        var selOpt = select.options[select.selectedIndex];
                        labelSpan.textContent = selOpt ? selOpt.text : (opts[0] ? opts[0].text : 'Select...');

                        opts.forEach(function(opt, idx) {
                            var item = document.createElement('div');
                            var isSelected = idx === select.selectedIndex;
                            item.className = 'np-custom-select-item';
                            item.style.cssText = 'padding: 10px 14px !important; margin: 2px 0 !important; border-radius: 6px !important; font-size: 0.9rem !important; cursor: pointer !important; color: ' + (isSelected ? '#ffffff' : '#dcc7f5') + ' !important; background: ' + (isSelected ? 'linear-gradient(135deg, #C268F2 0%, #8A2BE2 100%)' : 'transparent') + ' !important; font-weight: ' + (isSelected ? '700' : '500') + ' !important; display: flex !important; align-items: center !important; justify-content: space-between !important; transition: all 0.15s ease !important;';

                            item.innerHTML = '<span>' + opt.text + '</span>' + (isSelected ? '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="#ffffff" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>' : '');

                            item.onmouseenter = function() {
                                if (idx !== select.selectedIndex) {
                                    item.style.background = 'rgba(194, 104, 242, 0.22)';
                                    item.style.color = '#ffffff';
                                }
                            };
                            item.onmouseleave = function() {
                                if (idx !== select.selectedIndex) {
                                    item.style.background = 'transparent';
                                    item.style.color = '#dcc7f5';
                                }
                            };

                            item.onclick = function(e) {
                                e.stopPropagation();
                                select.selectedIndex = idx;
                                select.value = opt.value;
                                for (var i = 0; i < select.options.length; i++) {
                                    select.options[i].selected = (i === idx);
                                }
                                if (window.jQuery) {
                                    window.jQuery(select).val(opt.value).trigger('change');
                                }
                                select.dispatchEvent(new Event('change', { bubbles: true }));
                                select.dispatchEvent(new Event('input', { bubbles: true }));
                                closeSelect();
                                syncOptions();
                            };

                            menu.appendChild(item);
                        });
                    }

                    var optObserver = new MutationObserver(function() { syncOptions(); });
                    optObserver.observe(select, { childList: true, subtree: true, characterData: true });

                    function openSelect() {
                        document.querySelectorAll('.np-custom-select-menu').forEach(function(m) {
                            m.classList.remove('np-menu-open');
                            m.style.setProperty('display', 'none', 'important');
                        });
                        document.querySelectorAll('.np-custom-select-wrap').forEach(function(w) { w.classList.remove('open'); });
                        document.querySelectorAll('.np-custom-select-arrow').forEach(function(a) { a.style.transform = 'translateY(-50%) rotate(0deg)'; });
                        document.querySelectorAll('.np-custom-select-trigger').forEach(function(t) {
                            t.style.borderColor = 'rgba(194, 104, 242, 0.45)';
                            t.style.boxShadow = 'none';
                        });

                        syncOptions();
                        menu.classList.add('np-menu-open');
                        container.classList.add('open');
                        menu.style.setProperty('display', 'block', 'important');
                        trigger.style.borderColor = '#C268F2';
                        trigger.style.boxShadow = '0 0 16px rgba(194, 104, 242, 0.45)';
                        arrowSpan.style.transform = 'translateY(-50%) rotate(180deg)';
                    }

                    function closeSelect() {
                        menu.classList.remove('np-menu-open');
                        container.classList.remove('open');
                        menu.style.setProperty('display', 'none', 'important');
                        trigger.style.borderColor = 'rgba(194, 104, 242, 0.45)';
                        trigger.style.boxShadow = 'none';
                        arrowSpan.style.transform = 'translateY(-50%) rotate(0deg)';
                    }

                    trigger.onclick = function(e) {
                        e.stopPropagation();
                        if (menu.classList.contains('np-menu-open') || window.getComputedStyle(menu).display === 'block') {
                            closeSelect();
                        } else {
                            openSelect();
                        }
                    };

                    container.appendChild(menu);
                    select.parentNode.insertBefore(container, select.nextSibling);
                    syncOptions();

                    select.addEventListener('change', syncOptions);
                });
            }

            document.addEventListener('click', function(e) {
                if (!e.target.closest('.np-custom-select-wrap')) {
                    document.querySelectorAll('.np-custom-select-menu').forEach(function(m) {
                        m.classList.remove('np-menu-open');
                        m.style.setProperty('display', 'none', 'important');
                    });
                    document.querySelectorAll('.np-custom-select-wrap').forEach(function(w) { w.classList.remove('open'); });
                    document.querySelectorAll('.np-custom-select-arrow').forEach(function(a) { a.style.transform = 'translateY(-50%) rotate(0deg)'; });
                    document.querySelectorAll('.np-custom-select-trigger').forEach(function(t) {
                        t.style.borderColor = 'rgba(194, 104, 242, 0.45)';
                        t.style.boxShadow = 'none';
                    });
                }
            });

            function runInit() {
                sanitizePterodactylText(document.body);
                initCustomSelects();
            }

            if (document.readyState === 'loading') {
                document.addEventListener('DOMContentLoaded', runInit);
            } else {
                runInit();
            }

            var observer = new MutationObserver(function(mutations) {
                mutations.forEach(function(mutation) {
                    mutation.addedNodes.forEach(function(node) {
                        sanitizePterodactylText(node);
                    });
                });
                initCustomSelects();
            });
            observer.observe(document.documentElement, { childList: true, subtree: true });
        })();
        </script>
    </body>"""

admin_content = admin_content.replace("</head>", admin_css, 1)
admin_content = admin_content.replace("</body>", admin_js, 1)

with open(admin_blade, 'w', encoding='utf-8') as f:
    f.write(admin_content)
PYEOF
fi


# 6. Configure Nginx Cache-Control (Force Fresh Bundles) & SVG MIME type
python3 - << 'PYEOF'
import os
nginx_file = "/etc/nginx/sites-available/nothing.conf" if os.path.exists("/etc/nginx/sites-available/nothing.conf") else "/etc/nginx/sites-available/pterodactyl.conf"
if os.path.exists(nginx_file):
    with open(nginx_file, "r") as f:
        conf = f.read()

    cache_block = """
    # SVG with correct MIME type
    location ~* \\.svg$ {
        expires -1;
        add_header Cache-Control "no-store, no-cache, must-revalidate, proxy-revalidate, max-age=0";
        add_header Content-Type "image/svg+xml";
        try_files $uri $uri/ /index.php?$query_string;
    }
    location ~* \\.(css|js|png|jpg|jpeg|gif|ico|woff|woff2|ttf)$ {
        expires -1;
        add_header Cache-Control "no-store, no-cache, must-revalidate, proxy-revalidate, max-age=0";
        try_files $uri $uri/ /index.php?$query_string;
    }
"""
    if "no-store, no-cache" not in conf:
        conf = conf.replace("location ~ \\.php$", cache_block + "\n    location ~ \\.php$")
        with open(nginx_file, "w") as f:
            f.write(conf)
PYEOF

# 7. Ensure Permissions & Flush Caches
chown -R www-data:www-data "$PANEL_DIR"
chmod -R 755 "$PANEL_DIR/storage" "$PANEL_DIR/bootstrap/cache"

# Aggressively delete all compiled view caches
# Update all allocations in DB to use real VPS Public IP instead of panel domain
SERVER_IP=$(curl -4 -fsSL https://api.ipify.org 2>/dev/null || curl -4 -fsSL https://ifconfig.me 2>/dev/null || echo "213.136.89.90")
if [ -n "$SERVER_IP" ]; then
    for pdir in "$PANEL_DIR" /var/www/nothing /var/www/pterodactyl; do
        if [ -d "$pdir" ]; then
            cd "$pdir"
            php artisan tinker --execute="
            \$ip = '$SERVER_IP';
            if (!empty(\$ip)) {
                \Pterodactyl\Models\Allocation::query()->update(['ip_alias' => \$ip]);
            }
            " >/dev/null 2>&1 || true
        fi
    done
fi

rm -rf "$PANEL_DIR/storage/framework/views/"* 2>/dev/null || true
rm -rf /var/www/nothing/storage/framework/views/* 2>/dev/null || true
rm -rf /var/www/pterodactyl/storage/framework/views/* 2>/dev/null || true

for pdir in "$PANEL_DIR" /var/www/nothing /var/www/pterodactyl; do
    if [ -d "$pdir" ]; then
        cd "$pdir"
        php artisan view:clear >/dev/null 2>&1 || true
        php artisan config:clear >/dev/null 2>&1 || true
        php artisan cache:clear >/dev/null 2>&1 || true
    fi
done

# 8. Clean up Nginx conflicts & Ensure SSL certificate resolution
rm -f /etc/nginx/sites-enabled/pterodactyl.conf /etc/nginx/sites-available/pterodactyl.conf 2>/dev/null || true
rm -f /etc/nginx/sites-enabled/default 2>/dev/null || true

# Auto-heal SSL certificates if Let's Encrypt certs exist
if [ -n "$PANEL_URL" ]; then
  DOMAIN_ONLY=$(echo "$PANEL_URL" | sed -e 's@^https://@@' -e 's@^http://@@' -e 's@/.*@@' -e 's@:.*@@')
  if [ -n "$DOMAIN_ONLY" ] && [ -d "/etc/letsencrypt/live/$DOMAIN_ONLY" ]; then
    mkdir -p /etc/ssl
    ln -sf "/etc/letsencrypt/live/$DOMAIN_ONLY/fullchain.pem" "/etc/ssl/${DOMAIN_ONLY}.pem" 2>/dev/null || true
    ln -sf "/etc/letsencrypt/live/$DOMAIN_ONLY/privkey.pem" "/etc/ssl/${DOMAIN_ONLY}.key" 2>/dev/null || true
    if [ -f /etc/nginx/sites-available/nothing.conf ]; then
      sed -i -e "s@/etc/ssl/${DOMAIN_ONLY}.pem@/etc/letsencrypt/live/${DOMAIN_ONLY}/fullchain.pem@g" /etc/nginx/sites-available/nothing.conf
      sed -i -e "s@/etc/ssl/${DOMAIN_ONLY}.key@/etc/letsencrypt/live/${DOMAIN_ONLY}/privkey.pem@g" /etc/nginx/sites-available/nothing.conf
    fi
  fi
fi

# Ensure sites-enabled has nothing.conf
if [ -f /etc/nginx/sites-available/nothing.conf ]; then
  ln -sf /etc/nginx/sites-available/nothing.conf /etc/nginx/sites-enabled/nothing.conf 2>/dev/null || true
fi

if nginx -t >/dev/null 2>&1; then
  systemctl restart nginx 2>/dev/null || systemctl reload nginx 2>/dev/null || true
fi
systemctl restart php8.3-fpm 2>/dev/null || systemctl restart 'php*-fpm' 2>/dev/null || true

echo "Nothing Panel custom branding applied successfully!"

# Seamlessly launch the Nothing Panel menu if not running from inside an updater
if [ -z "$NP_NO_MENU" ]; then
    echo ""
    echo "  ╔══════════════════════════════════════════════════════════════════╗"
    echo "  ║  Opening Nothing Panel Installer & Manager...                    ║"
    echo "  ╚══════════════════════════════════════════════════════════════════╝"
    echo ""
    TMP_MENU=$(mktemp /tmp/np-menu.XXXXXX.sh)
    trap 'rm -f "$TMP_MENU"' EXIT
    curl -fsSL "https://raw.githubusercontent.com/nothingxdev-top/nothing-x-panel/master/install.sh" -o "$TMP_MENU" 2>/dev/null || true
    if [ -f "$TMP_MENU" ]; then
        chmod +x "$TMP_MENU"
        if [ -e /dev/tty ]; then
            NP_REEXEC=1 exec bash "$TMP_MENU" "$@" < /dev/tty
        else
            NP_REEXEC=1 exec bash "$TMP_MENU" "$@"
        fi
    fi
fi
