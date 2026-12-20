#!/bin/sh
# 生成云面板随机口令到 .env（已存在则不覆盖对应项）
set -eu
cd "$(dirname "$0")"
touch .env; chmod 600 .env
gen() { if command -v openssl >/dev/null 2>&1; then openssl rand -base64 24 | tr -d '\n'; else head -c 24 /dev/urandom | base64 | tr -d '\n'; fi; }
for key in CLOUD_PANEL_PASSWORD EXPORT_PASS; do
  if ! grep -q "^${key}=." .env; then echo "${key}=$(gen)" >> .env; echo "已生成 ${key}（见 .env，勿外泄）"; fi
done
echo "启动: docker compose --profile cloud up -d --build  然后打开 http://127.0.0.1:8555 用 .env 里的 CLOUD_PANEL_PASSWORD 登录"
