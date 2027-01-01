#!/usr/bin/env bash
#
# 更新并安装 feeds，先屏蔽不需要的源
# 必须在 openwrt 源码根目录执行（build.yml 已保证）
#
set -euo pipefail

# 要屏蔽的 feeds 源名（对应 feeds.conf.default 里 src-git 的第一个字段）
BLOCKED_FEEDS=(video)

FEEDS_CONF="feeds.conf.default"
if [ ! -f "$FEEDS_CONF" ]; then
  echo "::error::找不到 $FEEDS_CONF，当前目录: $PWD" >&2
  exit 1
fi

for feed in "${BLOCKED_FEEDS[@]}"; do
  # 整行删掉，不克隆也不安装；行首允许空白，匹配 src-git <feed> / src-git <feed>;分支
  sed -i "/^[[:space:]]*src-git[[:space:]]\+${feed}[[:space:]]/d" "$FEEDS_CONF"
  if grep -Eq "^[[:space:]]*src-git[[:space:]]+${feed}([[:space:]]|$)" "$FEEDS_CONF"; then
    echo "::error::$FEEDS_CONF 里仍有 ${feed} 源" >&2
    exit 1
  fi
  echo "==> 已屏蔽 feeds 源: ${feed}"
done

echo "==> feeds update -a"
./scripts/feeds update -a
echo "==> feeds install -a"
./scripts/feeds install -a

echo "✅ feeds.sh 完成"
