#!/bin/sh
# This opt-in test creates a temporary trigger and inserts test orders.
set -eu

cd "$(dirname "$0")"

sql() {
  kubectl --context=minikube -n food-ordering exec -i deployment/mysql -- \
    sh -c 'MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -u root "$MYSQL_DATABASE"'
}

cleanup() {
  printf '%s\n' 'DROP TRIGGER IF EXISTS setb_latency_test;' | sql
}

post() {
  curl -sS -w '\nHTTP %{http_code}\n' \
    -H 'Content-Type: application/json' \
    -d "{\"items\":[\"$1\"]}" \
    "${APP_URL:-http://127.0.0.1:18081}/api/orders"
}

cleanup
trap cleanup EXIT
trap 'exit 1' INT TERM
sql <<'SQL'
DELIMITER //
CREATE TRIGGER setb_latency_test BEFORE INSERT ON demo_orders FOR EACH ROW
BEGIN
  IF JSON_UNQUOTE(JSON_EXTRACT(NEW.items, '$[0]')) = 'setb-error' THEN
    SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Controlled monitoring test';
  ELSEIF JSON_UNQUOTE(JSON_EXTRACT(NEW.items, '$[0]')) = 'setb-delay' THEN
    DO SLEEP(1.6);
  END IF;
END//
DELIMITER ;
SQL
date -u
post setb-error || true
sleep 15
post setb-error || true
end=$(( $(date +%s) + 255 ))
while [ "$(date +%s)" -lt "$end" ]; do
  post setb-delay
  curl -fsS "${APP_URL:-http://127.0.0.1:18081}/api/menu" >/dev/null
done
date -u
