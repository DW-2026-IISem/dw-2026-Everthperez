#!/bin/bash
set -e
BASE=~/motores-bd-lab/services

echo "========================================"
echo "Iniciando motores de base de datos (lab)..."
echo "========================================"

for dir in mysql postgres mssql oracle; do
    echo ""
    echo ">>> Levantando $dir..."
    cd "$BASE/$dir"
    docker compose up -d
    echo "    $dir: OK"
done

echo ""
echo "========================================"
echo "Todos los motores iniciados."
echo "========================================"
