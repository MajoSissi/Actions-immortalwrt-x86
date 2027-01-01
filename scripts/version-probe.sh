#!/usr/bin/env bash
#
# 可复用的分支版本提取 + ADB 索引探测函数库（只定义函数，不修改调用者的 shell 选项）
#
# source 后可用：
#   extract_version <branch>
#       从任意分支名提取数字版本（25.12 / 24.12 / 25.12.1）或 SNAPSHOT
#   version_candidates <branch>
#       extract_version 的结果 + SNAPSHOT 兜底（去重），用于逐个探测
#   probe_adb_url <url>
#       判断 URL 是否为真正的 apk ADB 索引（Content-Type + "ADB" 魔数）
#   find_versioned_repo <url_template> <branch>
#       url_template 中用 %s 占位版本，按候选逐个探测，命中则输出 URL
#
# 也可直接运行：
#   version-probe.sh --version <branch>
#   version-probe.sh --candidates <branch>
#   version-probe.sh <branch> <url_template>
#
# CURL 环境变量可覆盖 curl 路径（便于测试）
#

# 只提取数字版本（如 25.12 / 24.12 / 25.12.1）或 SNAPSHOT，
# 不生成任何上游目录前缀，前缀/后缀由调用方自行拼接。
extract_version() {
  local branch="${1:-}" lower
  lower=$(printf '%s' "$branch" | tr '[:upper:]' '[:lower:]')

  # 快照/开发分支优先判定，避免分支名里的其它数字被误当成版本
  if [[ "$lower" == *snapshot* || "$lower" == master || "$lower" == main || "$lower" == latest ]]; then
    printf 'SNAPSHOT\n'
    return 0
  fi

  if [[ "$lower" =~ ([0-9]+(\.[0-9]+)+) ]]; then
    printf '%s\n' "${BASH_REMATCH[1]}"
  else
    printf 'SNAPSHOT\n'
  fi
}

# 提取结果 + SNAPSHOT 兜底（去重），供探测时按优先级尝试
version_candidates() {
  {
    extract_version "$1"
    printf 'SNAPSHOT\n'
  } | awk '!seen[$0]++'
}

# 只让真正的 ADB 索引通过：404 的 HTML 页面 / 目录列表都不是 ADB。
probe_adb_url() {
  local url="$1" curl_bin="${CURL:-curl}" header ct magic
  header=$("$curl_bin" -fsSI --max-time 15 "$url" 2>/dev/null) || return 1
  ct=$(awk 'tolower($1)=="content-type:" {print tolower($2)}' <<< "$header")
  [[ "$ct" == application/octet-stream* ]] || return 1
  magic=$("$curl_bin" -fsS --range 0-2 --max-time 15 "$url" 2>/dev/null | head -c 3) || return 1
  [ "$magic" = "ADB" ]
}

# 按候选版本探测 <url_template>，模板中的 %s 替换为版本，命中则输出 URL
find_versioned_repo() {
  local template="$1" branch="$2" ver url
  while IFS= read -r ver; do
    [ -n "$ver" ] || continue
    # shellcheck disable=SC2059
    url=$(printf "$template" "$ver")
    if probe_adb_url "$url"; then
      printf '%s\n' "$url"
      return 0
    fi
  done < <(version_candidates "$branch")
  return 1
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  case "${1:-}" in
    --version)
      [ $# -ge 2 ] || { echo "用法: version-probe.sh --version <branch>" >&2; exit 1; }
      extract_version "$2"
      ;;
    --candidates)
      [ $# -ge 2 ] || { echo "用法: version-probe.sh --candidates <branch>" >&2; exit 1; }
      version_candidates "$2"
      ;;
    *)
      if [ $# -lt 2 ]; then
        echo "用法: version-probe.sh <branch> <url_template>" >&2
        exit 1
      fi
      branch="$1"; template="$2"
      find_versioned_repo "$template" "$branch"
      ;;
  esac
fi
