#!/bin/sh
set -e

cd /var/www/html

# Ensure writable directories exist and have proper ownership
mkdir -p storage/framework/cache/data \
         storage/framework/sessions \
         storage/framework/views \
         storage/logs \
         bootstrap/cache \
         database

chown -R www-data:www-data storage bootstrap/cache database

# Create SQLite database file if using sqlite and it doesn't exist
if [ "${DB_CONNECTION:-sqlite}" = "sqlite" ] && [ ! -f database/database.sqlite ]; then
    touch database/database.sqlite
    chown www-data:www-data database/database.sqlite
fi

# Cache configuration, routes, and views if APP_KEY is set
if [ -n "$APP_KEY" ]; then
    php artisan config:cache
    php artisan route:cache
    php artisan view:cache
fi

# Start PHP-FPM in background, Nginx in foreground
php-fpm -D
exec nginx -g "daemon off;"
