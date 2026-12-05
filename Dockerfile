# Stage 1: Build frontend assets
FROM node:22-alpine AS assets
WORKDIR /app
COPY package.json package-lock.json ./
RUN npm ci
COPY resources resources
COPY public public
COPY vite.config.js ./
RUN npm run build

# Stage 2: Install PHP production dependencies
FROM composer:2 AS vendor
WORKDIR /app
COPY composer.json composer.lock ./
RUN composer install \
    --no-dev \
    --no-interaction \
    --prefer-dist \
    --optimize-autoloader \
    --no-scripts

# Stage 3: Minimal PHP 8.5 + Nginx runtime
FROM php:8.5-fpm-alpine

LABEL org.opencontainers.image.source="https://github.com/saifullahshams2/cash-register"

# Install nginx and required PHP extensions
COPY --from=mlocati/php-extension-installer /usr/bin/install-php-extensions /usr/local/bin/
RUN apk add --no-cache nginx \
    && install-php-extensions pdo_sqlite pdo_mysql mbstring gd zip bcmath \
    && rm -f /usr/local/bin/install-php-extensions \
    && mkdir -p /run/nginx

WORKDIR /var/www/html

# Copy configuration files
COPY docker/nginx.conf /etc/nginx/nginx.conf
COPY docker/php.ini /usr/local/etc/php/conf.d/99-app.ini
COPY docker/entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Copy application code, vendor, and built assets
COPY . .
COPY --from=vendor /app/vendor ./vendor
COPY --from=assets /app/public/build ./public/build

# Create storage symlink
RUN php artisan storage:link || true

EXPOSE 80

ENTRYPOINT ["/entrypoint.sh"]
