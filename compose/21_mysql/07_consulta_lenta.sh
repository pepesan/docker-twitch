#!/bin/bash

set -e

docker compose exec mysql mysql -u root -proot -e 'SELECT SLEEP(11), "Probando el slow log";'

docker compose exec mysql cat /var/lib/mysql/slow-queries.log

docker compose exec mysql mysqldumpslow /var/lib/mysql/slow-queries.log