# 🚀 WG-Easy + Nginx Proxy Manager Auto Installer

A simple interactive Bash script (`xtc-wg.sh`) to install, manage, and
completely remove:

-   WireGuard VPN via **wg-easy**
-   Reverse proxy & SSL via **Nginx Proxy Manager**
-   Fully Docker-based deployment

Designed for Ubuntu VPS (20.04 / 22.04 / 24.04).

------------------------------------------------------------------------

## ✨ Features

-   Interactive CLI menu
-   Install or update full VPN stack
-   Clean full removal (containers, volumes, network, images)
-   Change WireGuard password securely
-   Change Nginx Proxy Manager admin password
-   Uses `htpasswd -nbB` (bcrypt) for password hashing
-   Automatically escapes `$` to avoid Docker Compose variable expansion
    issues
-   No `.env` file required
-   Idempotent-safe behavior

------------------------------------------------------------------------

## 📦 Requirements

-   Ubuntu VPS
-   Root access
-   Open ports:
    -   `80`
    -   `443`
    -   `51820/udp`

------------------------------------------------------------------------

## 🚀 Installation

Clone or upload the script:

    nano xtc-wg.sh

Paste the script content.

Make it executable:

    chmod +x xtc-wg.sh

Run:

    sudo ./xtc-wg.sh

------------------------------------------------------------------------

## 🌐 After Installation -- Configure Proxy Host

After installation completes:

1.  Open Nginx Proxy Manager:

        http://YOUR_SERVER_IP:81

2.  Login with default credentials:

        admin@example.com
        changeme

3.  Go to **Proxy Hosts → Add Proxy Host**

4.  Configure:

    -   **Domain Names**: your domain (e.g. vpn.yourdomain.com)

    -   **Forward Hostname / IP**:

            wg-easy

    -   **Forward Port**:

            51821

    -   **Scheme**:

            http

5.  Enable:

    -   Websockets Support
    -   Block Common Exploits

6.  Go to SSL tab:

    -   Request a new SSL certificate
    -   Enable Force SSL
    -   Enable HTTP/2

Save and apply.

Your WireGuard UI will now be accessible at:

    https://yourdomain.com

------------------------------------------------------------------------

## 🖥 Menu Options

    1) Install / Update
    2) Remove EVERYTHING
    3) Change WireGuard Password
    4) Change NPM Admin Password

------------------------------------------------------------------------

## 🔐 Password Handling

WireGuard password hashing uses:

    htpasswd -nbB admin 'yourpassword'

Only the bcrypt hash is stored.

⚠ Docker Compose expands `$` by default.\
The script automatically converts:

    $2y$05$hash

into:

    $$2y$$05$$hash

to prevent environment variable parsing issues.

------------------------------------------------------------------------

## 🔁 Change WireGuard Password

The script will:

1.  Generate bcrypt hash
2.  Escape `$` properly
3.  Backup existing docker-compose.yml
4.  Recreate containers safely

------------------------------------------------------------------------

## 🧹 Full Removal Mode

Remove mode deletes:

-   wg-easy container
-   NPM container
-   Docker volumes
-   Docker network
-   Docker images
-   Firewall rules added by script
-   sysctl IP forwarding entry
-   `/opt/vpn-stack` directory

System will return to a clean state.

------------------------------------------------------------------------

## 📁 Project Structure

    /opt/vpn-stack/
     ├── docker-compose.yml
     ├── wg-data/
     ├── npm-data/
     └── npm-letsencrypt/

------------------------------------------------------------------------

## 🛠 Troubleshooting

### Unauthorized Login

-   Clear browser cache

-   Verify correct hash:

    docker inspect wg-easy \| grep PASSWORD_HASH

### Docker Compose warns about variables not set

This happens if `$` is not escaped.\
The script already handles this automatically.

------------------------------------------------------------------------

## ⚠ Security Notes

-   Always use strong passwords.
-   Do not expose NPM admin panel publicly without protection.
-   Consider enabling firewall and fail2ban for production use.
-   Use a proper domain with valid DNS pointing to your VPS.

------------------------------------------------------------------------

## 📜 License

MIT License

------------------------------------------------------------------------

## 🤝 Contributing

Pull requests are welcome.\
If you find a bug or improvement opportunity, open an issue.

------------------------------------------------------------------------

## ⭐ Credits

-   wg-easy
-   Nginx Proxy Manager
-   Docker
