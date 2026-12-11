#!/usr/bin/env bash
set -euo pipefail

INSTALL_SAMPLE_DATA="${INSTALL_SAMPLE_DATA:-false}"
for arg in "$@"; do
  case "$arg" in
    --sample-data)
      INSTALL_SAMPLE_DATA="true"
      ;;
  esac
done

# Load .env if present
if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  source .env
  set +a
fi

mkdir -p src

if [ ! -f src/composer.json ]; then
  echo "Installing Magento 2 via Composer into ./src (synced with container)..."
  docker compose exec -T web composer create-project \
    --repository-url=https://repo.magento.com/ \
    magento/project-community-edition /var/www/html
else
  echo "src/composer.json already exists, skipping composer create-project."
fi

echo "Running Magento 2 setup:install..."
docker compose exec -T web php bin/magento setup:install \
  --base-url="${MAGENTO_BASE_URL:-http://localhost:8080/}" \
  --db-host=db \
  --db-name="${MYSQL_DATABASE:-magento}" \
  --db-user="${MYSQL_USER:-magento}" \
  --db-password="${MYSQL_PASSWORD:-magento}" \
  --admin-firstname="${MAGENTO_ADMIN_FIRSTNAME:-Admin}" \
  --admin-lastname="${MAGENTO_ADMIN_LASTNAME:-User}" \
  --admin-email="${MAGENTO_ADMIN_EMAIL:-admin@example.com}" \
  --admin-user="${MAGENTO_ADMIN_USER:-admin}" \
  --admin-password="${MAGENTO_ADMIN_PASSWORD:-Admin123!}" \
  --language="${MAGENTO_LANGUAGE:-en_US}" \
  --currency="${MAGENTO_CURRENCY:-USD}" \
  --timezone="${MAGENTO_TIMEZONE:-America/Chicago}" \
  --use-rewrites=1 \
  --search-engine=opensearch \
  --opensearch-host=opensearch \
  --opensearch-port=9200

if [ "$INSTALL_SAMPLE_DATA" = "true" ]; then
  echo "Deploying Magento 2 sample data..."
  docker compose exec -T web php bin/magento sampledata:deploy
  docker compose exec -T web php bin/magento setup:upgrade
fi

echo "Deploying static content and setting permissions..."
docker compose exec -T web php bin/magento deploy:mode:set developer
docker compose exec -T web chown -R www-data:www-data /var/www/html/var /var/www/html/generated /var/www/html/pub/static

echo "Magento 2 is ready at ${MAGENTO_BASE_URL:-http://localhost:8080/}"
