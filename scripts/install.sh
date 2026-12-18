#!/usr/bin/env bash
# Installs Holiday Rush on top of the contest's SCO setup (run ./setup.sh from the contest repo first).
set -uo pipefail
export MSYS_NO_PATHCONV=1            # Git Bash: keep /tmp paths as they are
cd "$(dirname "$0")/.."              # run from the repo root so all paths are relative

SCO_CONTAINER="${SCO_CONTAINER:-sco-ce-setup-sco-1}"
SCO_URL="${SCO_URL:-http://localhost:52773}"
SCO_USER="${SCO_USER:-superuser}"
SCO_PASSWORD="${SCO_PASSWORD:-SYS}"
DATA_REPO="https://github.com/isc-chlangle/sc-developer-contest-setup.git"
DATA_COMMIT="90f15b90705043aab2cd79092db925acc3604a62"   # contest dataset commit used for all numbers in the README

docker ps --format '{{.Names}}' | grep -qx "$SCO_CONTAINER" || { echo "Container $SCO_CONTAINER is not running. Run the contest's ./setup.sh first."; exit 1; }

echo "== Fetching the contest dataset"
if [ ! -d .cache/contest-data ]; then
  git clone --quiet "$DATA_REPO" .cache/contest-data || { echo "Could not clone the dataset repo"; exit 1; }
  if [ -n "$DATA_COMMIT" ]; then git -C .cache/contest-data checkout --quiet "$DATA_COMMIT"; fi
fi

echo "== Copying files into the container"
docker exec -u root "$SCO_CONTAINER" rm -rf /tmp/dataset /tmp/hr /tmp/humidity.csv
docker exec -u root "$SCO_CONTAINER" mkdir -p /tmp/hr
docker cp .cache/contest-data/dataset "$SCO_CONTAINER:/tmp/dataset"
docker cp src "$SCO_CONTAINER:/tmp/hr/"
docker cp data/humidity_LOC-WARE-001.csv "$SCO_CONTAINER:/tmp/humidity.csv"
docker exec -u root "$SCO_CONTAINER" chmod -R a+rX /tmp/dataset /tmp/hr /tmp/humidity.csv
docker exec "$SCO_CONTAINER" ls /tmp/hr/src/HolidayRush/Install.cls || { echo "Copy failed: Install.cls not found in the container"; exit 1; }

echo "== Running the installer inside SCO"
docker exec -i "$SCO_CONTAINER" iris session IRIS -U SC <<'EOF'
do $system.OBJ.Load("/tmp/hr/src/HolidayRush/Install.cls","ck")
do ##class(HolidayRush.Install).Run()
halt
EOF

echo "== Creating the Business KPIs"
for f in src/kpis/*.json; do
  resp=$(curl -s --max-time 60 -w '\n%{http_code}' -u "$SCO_USER:$SCO_PASSWORD" -X POST \
    -H 'Content-Type: application/json' --data-binary "@$f" "$SCO_URL/api/SC/scbi/v1/kpi/definitions") || resp=$'\ncurl error'
  code=$(printf '%s' "$resp" | tail -n 1)
  echo "$(basename "$f" .json): HTTP $code"
  if [ "$code" != "200" ]; then printf '%s\n' "$resp" | head -c 300; echo; fi
done

echo "== Checks (expected: on-time about 83, late orders 1035, revenue 361968.39, 35 humidity issues)"
for k in SupplierOnTimeDelivery LateSalesOrders RevenueByProduct HighHumidityReadings; do
  echo "$k: $(curl -s --max-time 60 -u "$SCO_USER:$SCO_PASSWORD" "$SCO_URL/api/SC/scbi/v1/kpi/values/$k" | head -c 200)"
done
echo "Next lot for PART004: $(curl -s --max-time 60 -u "$SCO_USER:$SCO_PASSWORD" "$SCO_URL/api/SC/holidayrush/v1/lots/next?item=PART004" | head -c 300)"

echo ""
echo "Next: open http://localhost:3000, go to Dashboard and add the five KPI tiles (see 'Dashboard tiles' in README.md)."