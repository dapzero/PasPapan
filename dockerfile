FROM php:8.3-fpm-alpine

# ---- Dependensi sistem ----
RUN apk add --no-cache \
    nginx \
    supervisor \
    mysql-client \
    libpng-dev \
    libjpeg-turbo-dev \
    freetype-dev \
    libzip-dev \
    oniguruma-dev \
    libxml2-dev \
    zip \
    unzip \
    curl \
    bash \
    nodejs \
    npm \
    build-base \
    python3

# ---- Install ekstensi PHP ----
RUN docker-php-ext-configure gd --with-freetype --with-jpeg \
    && docker-php-ext-install \
        pdo \
        pdo_mysql \
        mbstring \
        exif \
        pcntl \
        bcmath \
        gd \
        zip

# ---- Install Bun ----
RUN curl -fsSL https://bun.sh/install | bash \
    && mv /root/.bun/bin/bun /usr/local/bin/bun \
    && rm -rf /var/cache/apk/*

# ---- Install Composer ----
COPY --from=composer:latest /usr/bin/composer /usr/bin/composer

WORKDIR /var/www/paspapan

# ---- Salin file dependency lebih dulu ----
COPY composer.json composer.lock* package.json bun.lockb* ./

# ---- Install dependency PHP (tanpa script) ----
RUN composer install --no-dev --optimize-autoloader --no-interaction --prefer-dist --ignore-platform-reqs --no-scripts

# ---- Install dependency Node (Bun) ----
RUN bun install --frozen-lockfile

# ... setelah COPY . . dan sebelum chown ...
COPY . .

# Hapus folder yang akan di-mount sebagai volume agar tidak bentrok
RUN rm -rf /var/www/paspapan/storage/app
RUN rm -rf /var/www/paspapan/storage/framework/testing
RUN rm -rf /var/www/paspapan/storage/framework/cache
# (Tambahkan folder lain jika nanti muncul error serupa)

# Hapus direktori yang mungkin terbawa dari host
RUN rm -rf /var/www/paspapan/storage/framework/testing

# Atur permission
RUN chown -R www-data:www-data /var/www/paspapan

# ---- Jalankan ulang script post-autoload-dump ----
RUN composer run-script post-autoload-dump

# ---- Salin konfigurasi Nginx & Supervisor ----
COPY docker/nginx.conf /etc/nginx/http.d/default.conf
COPY docker/supervisord.conf /etc/supervisor/conf.d/supervisord.conf

EXPOSE 80

CMD ["/usr/bin/supervisord", "-c", "/etc/supervisor/conf.d/supervisord.conf"]
