#!/bin/bash

set -euo pipefail

pw=$(op item get db-backups-key-production-main --reveal --fields password)

for app in vdrb-mv vdrb-kas; do
  db_name="${app}_development"
  dump_file="${1:-$(date --iso)}-${app}.dump.enc"
  # The dump contains no CREATE DATABASE or USE statement, the database name in its header
  # is just a comment. So it is restored into whichever database mysql is pointed at.
  mysql -e "CREATE DATABASE IF NOT EXISTS \`${db_name}\`"
  cat "$dump_file" |
    openssl aes-256-cbc -md sha256 -iter 20000 -pass pass:$pw -salt -pbkdf2 -d |
    zstd -d |
    mysql "$db_name"
done
