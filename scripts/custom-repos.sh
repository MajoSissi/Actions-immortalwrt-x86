#!/usr/bin/env bash
#
# 编译阶段注入自定义 apk 源和签名公钥
# 必须在 openwrt 源码根目录执行（build.yml 已保证）
#
# 用法: custom-repos.sh <源码分支>  例如 openwrt-25.12 / master / imm-25.12
#
# 结果（两处都写，保证编进镜像且 apk 包自身也带同样配置）：
#   package/system/apk/files/customfeeds.list   -> /etc/apk/repositories.d/customfeeds.list
#   files/etc/apk/repositories.d/customfeeds.list -> 直接覆盖 rootfs
#   files/etc/apk/keys/<name>.pem                -> /etc/apk/keys/<name>.pem
#
# 动态版本的源先经 scripts/version-probe.sh 归一化候选版本并探测 ADB 索引，命中才加入。
#
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=version-probe.sh
source "$SCRIPT_DIR/version-probe.sh"

BRANCH="${1:-}"
if [ -z "$BRANCH" ]; then
  echo "::error::用法: custom-repos.sh <源码分支>" >&2
  exit 1
fi

REPO_FILES="package/system/apk/files/customfeeds.list"
CURL="${CURL:-curl}"

# 公钥正文校验：必须是 PEM 格式的公钥（apk 用 ECDSA P-256）
is_apk_pubkey() {
  local content="$1"
  grep -q '^-----BEGIN PUBLIC KEY-----' <<< "$content" &&
    grep -q '^-----END PUBLIC KEY-----' <<< "$content"
}

# 下载公钥到 files/etc/apk/keys/<name>.pem，并校验内容
install_key() {
  local name="$1" url="$2" content dest
  content=$("$CURL" -fsS --max-time 20 -w '%{http_code}' "$url" 2>/dev/null) || {
    echo "::error::下载公钥失败: $url" >&2
    return 1
  }
  # 末尾 3 字节是 HTTP 状态码，其余是正文；避免把 404 页面当公钥
  if [ "${content: -3}" != "200" ]; then
    echo "::error::下载公钥失败 (HTTP ${content: -3}): $url" >&2
    return 1
  fi
  content="${content%???}"
  if ! is_apk_pubkey "$content"; then
    echo "::error::公钥不是有效的 PEM 公钥: $url" >&2
    return 1
  fi
  mkdir -p files/etc/apk/keys
  dest="files/etc/apk/keys/${name}.pem"
  printf '%s' "$content" > "$dest"
  echo "==> 公钥: $name <- $url"
}

# 追加源（去重）
REPOS=()
add_repo() {
  local url="$1" existing
  for existing in "${REPOS[@]+"${REPOS[@]}"}"; do
    [ "$existing" = "$url" ] && return 0
  done
  REPOS+=("$url")
  echo "==> 源: $url"
}

mkdir -p files/etc/apk/repositories.d

# 1. nikki：路径带版本目录，使用版本模板探测（前缀由调用方拼接）
# 数字版本形如 openwrt-25.12，快照目录则是 SNAPSHOT（无 openwrt- 前缀）
NIKKI_REPO=""
if ! NIKKI_REPO=$(find_versioned_repo "https://nikkinikki.pages.dev/openwrt-%s/x86_64/nikki/packages.adb" "$BRANCH"); then
  NIKKI_REPO=$(find_versioned_repo "https://nikkinikki.pages.dev/%s/x86_64/nikki/packages.adb" "$BRANCH") || true
fi
if [ -n "$NIKKI_REPO" ]; then
  echo "==> 探测命中 nikki 源: $NIKKI_REPO"
  add_repo "$NIKKI_REPO"
  install_key nikki "https://nikkinikki.pages.dev/public-key.pem"
else
  echo "::warning::nikkinikki.pages.dev 没有适配分支 $BRANCH 的 ADB 源，跳过"
fi

# 2. eamonxg：固定 snapshots/apk 路径
EAMONXG_REPO="https://openwrt.eamonxg.fun/snapshots/apk/packages.adb"
EAMONXG_KEY="https://openwrt.eamonxg.fun/eamonxg.pem"
if probe_adb_url "$EAMONXG_REPO"; then
  add_repo "$EAMONXG_REPO"
  install_key eamonxg "$EAMONXG_KEY"
else
  echo "::warning::$EAMONXG_REPO 不可用，跳过"
fi

# 写入：apk 包的安装文件 + files/ 覆盖层
if [ "${#REPOS[@]}" -gt 0 ]; then
  {
    echo "# add your custom package feeds here"
    echo "#"
    echo "# http://www.example.com/path/to/files/packages.adb"
    printf '%s\n' "${REPOS[@]}"
  } > "$REPO_FILES"
  cp "$REPO_FILES" files/etc/apk/repositories.d/customfeeds.list
  echo "==> 已写入自定义源 (${#REPOS[@]} 条):"
  cat files/etc/apk/repositories.d/customfeeds.list
fi

echo "✅ custom-repos.sh 完成"
