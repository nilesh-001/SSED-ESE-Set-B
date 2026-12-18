#!/bin/sh
set -eu

order=${1:-}
case "$order" in
  FOOD-[0-9a-fA-F-]*) ;;
  *)
    echo "Usage: sh proof.sh FOOD-<order-uuid>" >&2
    exit 2
    ;;
esac

row=$(printf "SELECT id, items, created_at FROM demo_orders WHERE id='%s';\n" "$order" |
  kubectl --context=minikube -n food-ordering exec -i deployment/mysql -- \
    sh -c 'MYSQL_PWD="$MYSQL_PASSWORD" mysql -u "$MYSQL_USER" "$MYSQL_DATABASE"')

printf '%s\n' "$row" | grep -F "$order"
