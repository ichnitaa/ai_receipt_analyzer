#!/bin/bash
# Run from inside backend_laravel/ :  bash serve.sh
# (artisan serve cannot raise the upload limit, so we start php -S with the same router Laravel uses)
cd "$(dirname "$0")"
php -d upload_max_filesize=12M -d post_max_size=13M \
    -S 0.0.0.0:8000 -t public \
    vendor/laravel/framework/src/Illuminate/Foundation/resources/server.php
