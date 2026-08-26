#!/bin/bash
set -e
BASE=~/motores-bd-lab/services

echo "========================================"
echo "Deteniendo motores de base de datos (lab)..."
echo "========================================"

for dir in mysql postgres mssql oracle; do
    echo ""
    echo ">>> Deteniendo $dir..."
    cd "$BASE/$dir"
    docker compose down
    echo "    $dir: OK"
done

echo ""
echo "========================================"
echo "Todos los motores detenidos."
echo "========================================"
