# Magento 2 Docker Stack (LAMP + OpenSearch + Adminer)

A Docker Compose environment for running Magento 2 on a LAMP stack (Linux, Apache, MySQL 8.0, PHP 8.2) with OpenSearch and Adminer, featuring live file synchronization between your host and container.

## Services

| Service | Container | Port | Description |
| :--- | :--- | :--- | :--- |
| `web` | `magento2_web` | `8080` | PHP 8.2 + Apache (`DocumentRoot` at `/var/www/html/pub`) |
| `db` | `magento2_db` | `3306` | MySQL 8.0 |
| `opensearch` | `magento2_opensearch` | `9200`, `9600` | OpenSearch 2.12.0 (single-node, security plugin disabled for local dev) |
| `adminer` | `magento2_adminer` | `8081` | Web-based database management UI |

## Live File Sync

The `./src` directory on your host is bind-mounted to `/var/www/html` inside the `web` container. Any code changes made on your host are immediately reflected in the container.

## Quick Start

1. **Configure environment variables:**
   ```bash
   cp .env.example .env
   ```
   Edit `.env` if you want to customize database credentials, base URL, or admin user details.

2. **Build and start the containers:**
   ```bash
   docker compose up -d --build
   ```

3. **Install Magento 2:**
   ```bash
   ./setup-magento.sh
   ```
   To include Magento 2 sample data:
   ```bash
   ./setup-magento.sh --sample-data
   ```
   > **Note:** Composer will prompt for your Magento Marketplace **Public Key** (username) and **Private Key** (password) when downloading `magento/project-community-edition` from `repo.magento.com`.

4. **Access the services:**
   - **Magento Storefront:** http://localhost:8080/
   - **Adminer:** http://localhost:8081/ (System: `MySQL`, Server: `db`, Username: `magento`, Password: `magento`, Database: `magento`)
   - **OpenSearch:** http://localhost:9200/

## Useful Commands

Run Magento CLI commands inside the `web` container:
```bash
docker compose exec web php bin/magento cache:flush
docker compose exec web php bin/magento indexer:reindex
docker compose exec web php bin/magento setup:upgrade
```
