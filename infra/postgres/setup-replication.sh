#!/bin/bash
# =============================================================
# setup-replication.sh
# Sets up PostgreSQL native logical replication
# (Publisher on OLTP → Subscriber on OLAP)
#
# Run AFTER both dp-oltp and dp-olap are healthy.
# =============================================================

set -e

OLTP_HOST="${OLTP_POSTGRES_HOST:-localhost}"
OLTP_PORT="${OLTP_POSTGRES_PORT:-5432}"
OLTP_DB="${OLTP_POSTGRES_DB:-erp}"
OLTP_USER="${OLTP_POSTGRES_USER:-postgres}"
OLTP_PASSWORD="${OLTP_POSTGRES_PASSWORD:-postgres_oltp_password}"

OLAP_HOST="${OLAP_POSTGRES_HOST:-localhost}"
OLAP_PORT="${OLAP_POSTGRES_PORT:-5433}"
OLAP_DB="${OLAP_POSTGRES_DB:-dwh}"
OLAP_USER="${OLAP_POSTGRES_USER:-postgres}"
OLAP_PASSWORD="${OLAP_POSTGRES_PASSWORD:-postgres_olap_password}"

REPL_USER="${OLTP_REPLICATION_USER:-replicator}"
REPL_PASSWORD="${OLTP_REPLICATION_PASSWORD:-replicator_password}"

export PGPASSWORD="${OLAP_PASSWORD}"

echo "================================================"
echo " PostgreSQL Native Logical Replication Setup"
echo "================================================"

# ─── Wait for OLTP ───────────────────────────────────────────
echo "⏳  Waiting for OLTP (dp-oltp:${OLTP_PORT})..."
until PGPASSWORD="${OLTP_PASSWORD}" psql \
    -h "${OLTP_HOST}" -p "${OLTP_PORT}" -U "${OLTP_USER}" -d "${OLTP_DB}" \
    -c "SELECT 1" > /dev/null 2>&1; do
  sleep 2
done
echo "✅  OLTP is ready."

# ─── Wait for OLAP ───────────────────────────────────────────
echo "⏳  Waiting for OLAP (${OLAP_HOST}:${OLAP_PORT})..."
until psql -h "${OLAP_HOST}" -p "${OLAP_PORT}" -U "${OLAP_USER}" -d "${OLAP_DB}" \
    -c "SELECT 1" > /dev/null 2>&1; do
  sleep 2
done
echo "✅  OLAP is ready."

# ─── Check if subscription already exists ────────────────────
SUB_EXISTS=$(psql -h "${OLAP_HOST}" -p "${OLAP_PORT}" -U "${OLAP_USER}" -d "${OLAP_DB}" \
    -tAc "SELECT COUNT(*) FROM pg_subscription WHERE subname = 'erp_subscription';")

if [ "${SUB_EXISTS}" -gt "0" ]; then
  echo "ℹ️   Subscription 'erp_subscription' already exists. Skipping."
  exit 0
fi

# ─── Create subscription on OLAP ─────────────────────────────
echo "📡  Creating subscription on OLAP..."
psql -h "${OLAP_HOST}" -p "${OLAP_PORT}" -U "${OLAP_USER}" -d "${OLAP_DB}" <<EOF
CREATE SUBSCRIPTION erp_subscription
  CONNECTION 'host=${OLTP_HOST} port=${OLTP_PORT} dbname=${OLTP_DB} user=${REPL_USER} password=${REPL_PASSWORD}'
  PUBLICATION erp_publication
  WITH (
    copy_data = true,
    create_slot = true,
    enabled = true,
    synchronous_commit = 'off'
  );
EOF

echo ""
echo "✅  Subscription created successfully!"
echo ""
echo "──────────────────────────────────────────────────"
echo " Verify on OLAP:"
echo "   psql -h ${OLAP_HOST} -p ${OLAP_PORT} -U ${OLAP_USER} -d ${OLAP_DB}"
echo "   SELECT subname, subenabled FROM pg_subscription;"
echo ""
echo " Verify replication slot on OLTP:"
echo "   psql -h ${OLTP_HOST} -p ${OLTP_PORT} -U ${OLTP_USER} -d ${OLTP_DB}"
echo "   SELECT slot_name, active FROM pg_replication_slots;"
echo "──────────────────────────────────────────────────"
