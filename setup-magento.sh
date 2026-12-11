#!/usr/bin/env bash
set -euo pipefail

INSTALL_SAMPLE_DATA="${INSTALL_SAMPLE_DATA:-false}"
MAGENTO_VERSION="${MAGENTO_VERSION:-}"
for arg in "$@"; do
  case "$arg" in
    --sample-data)
      INSTALL_SAMPLE_DATA="true"
      ;;
    --version=*)
      MAGENTO_VERSION="${arg#*=}"
      ;;
  esac
done

# Load .env (required)
if [ ! -f .env ]; then
  echo "Error: .env file not found. Copy .env.example to .env and configure it first." >&2
  exit 1
fi
set -a
# shellcheck disable=SC1091
source .env
set +a

mkdir -p src

if [ ! -f src/composer.json ]; then
  PACKAGE="magento/project-community-edition"
  if [ -n "$MAGENTO_VERSION" ]; then
    PACKAGE="${PACKAGE}=${MAGENTO_VERSION}"
  fi
  echo "Installing ${PACKAGE} via Composer into ./src (synced with container)..."
  docker compose exec web sh -c "rm -rf /tmp/magento && composer create-project --no-security-blocking --repository-url=https://repo.magento.com/ '${PACKAGE}' /tmp/magento && cp -a /tmp/magento/. /var/www/html/ && rm -rf /tmp/magento"
else
  echo "src/composer.json already exists, skipping composer create-project."
fi

echo "Running Magento 2 setup:install..."
docker compose exec -T web php bin/magento setup:install \
  --base-url="${MAGENTO_BASE_URL}" \
  --db-host=db \
  --db-name="${MYSQL_DATABASE}" \
  --db-user="${MYSQL_USER}" \
  --db-password="${MYSQL_PASSWORD}" \
  --admin-firstname="${MAGENTO_ADMIN_FIRSTNAME}" \
  --admin-lastname="${MAGENTO_ADMIN_LASTNAME}" \
  --admin-email="${MAGENTO_ADMIN_EMAIL}" \
  --admin-user="${MAGENTO_ADMIN_USER}" \
  --admin-password="${MAGENTO_ADMIN_PASSWORD}" \
  --language="${MAGENTO_LANGUAGE}" \
  --currency="${MAGENTO_CURRENCY}" \
  --timezone="${MAGENTO_TIMEZONE}" \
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

echo "Magento 2 is ready at ${MAGENTO_BASE_URL}"
