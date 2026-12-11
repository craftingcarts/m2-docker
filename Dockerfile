FROM php:8.2-apache

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    git \
    unzip \
    curl \
    libfreetype6-dev \
    libjpeg62-turbo-dev \
    libpng-dev \
    libwebp-dev \
    libicu-dev \
    libxml2-dev \
    libxslt1-dev \
    libzip-dev \
    libsodium-dev \
    libonig-dev \
    default-mysql-client \
    && rm -rf /var/lib/apt/lists/*

# Configure and install PHP extensions required by Magento 2
RUN docker-php-ext-configure gd --with-freetype --with-jpeg --with-webp \
    && docker-php-ext-install -j$(nproc) \
        bcmath \
        ctype \
        dom \
        gd \
        intl \
        mbstring \
        opcache \
        pdo_mysql \
        simplexml \
        soap \
        sockets \
        sodium \
        xsl \
        zip

# Recommended PHP settings for Magento 2
RUN { \
    echo 'memory_limit = 2G'; \
    echo 'max_execution_time = 1800'; \
    echo 'zlib.output_compression = On'; \
    echo 'opcache.enable = 1'; \
    echo 'opcache.save_comments = 1'; \
    echo 'opcache.validate_timestamps = 1'; \
} > /usr/local/etc/php/conf.d/magento.ini

# Enable Apache mod_rewrite and headers
RUN a2enmod rewrite headers

# Copy custom Apache VirtualHost configuration
COPY apache/000-default.conf /etc/apache2/sites-available/000-default.conf

# Install Composer
COPY --from=composer:2 /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/html

# Ensure proper permissions for www-data
RUN chown -R www-data:www-data /var/www/html

EXPOSE 80
