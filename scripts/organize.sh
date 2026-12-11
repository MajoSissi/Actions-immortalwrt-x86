#!/usr/bin/env bash
#
# 整理产物：清杂项 -> 重算校验和 -> 生成 Release 说明（x86-64 专用）
#
# 依赖环境变量: GITHUB_WORKSPACE / GITHUB_ENV / BRANCH / WRT_HASH / KERNEL_VERSION(可选)
#
set -euo pipefail
shopt -s nullglob

: "${GITHUB_ENV:?GITHUB_ENV 未设置}"
: "${GITHUB_WORKSPACE:?GITHUB_WORKSPACE 未设置}"

TARGET_DIRS=(openwrt/bin/targets/*/*/)
if [ "${#TARGET_DIRS[@]}" -ne 1 ]; then
  echo "::error::期望恰好一个产物目录，实际 ${#TARGET_DIRS[@]} 个：${TARGET_DIRS[*]}" >&2
  exit 1
fi
cd "${TARGET_DIRS[0]}"
echo "==> 产物目录: $PWD"

# 1. 不需要上传的东西：
#    * .bin 是单独的 kernel.bin，ext4 整盘镜像里已经包含内核，不需要单独发
#    * .json/.buildinfo/.manifest 是编译中间产物
rm -f ./*.buildinfo ./*.json ./*.manifest ./sha256sums ./*.bin
rm -rf ./packages

# 2. 重命名后原来的 sha256sums 已经对不上，重算一份
{
  for f in *; do
    [ -f "$f" ] || continue
    if [ "$f" = "sha256sums" ]; then continue; fi
    printf '%s *%s\n' "$(sha256sum -- "$f" | awk '{print $1}')" "$f"
  done
} > sha256sums

echo "FIRMWARE=$PWD" >> "$GITHUB_ENV"

# 3. Release 说明
{
  echo "🎉 X86-64 平台"
  echo
  echo "- 源码分支：\`${BRANCH}\`（${WRT_HASH:-unknown}）"
  if [ -n "${KERNEL_VERSION:-}" ]; then
    echo "- 内核版本：\`${KERNEL_VERSION}\`"
  fi
  echo "- 默认 IP：\`192.168.10.1\`"
  echo "- 文件系统：\`ext4\`"
  echo "- 引导：\`BIOS + UEFI\` 双支持"
  echo "- 构建时间：$(date '+%Y-%m-%d %H:%M %Z')（run #${GITHUB_RUN_NUMBER}）"
  echo
  echo "> 校验和见 \`sha256sums\`。"
} > "$GITHUB_WORKSPACE/release.txt"

echo "==> 产物清单:"
ls -lh
echo "✅ organize.sh 完成"
