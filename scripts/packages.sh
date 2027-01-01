#!/usr/bin/env bash
#
# 处理 feeds 里的插件，并克隆需要覆盖/新增的第三方插件
# 必须在 openwrt 源码根目录执行（build.yml 已保证）
#
set -euo pipefail

clone() {
  local url="$1" dir="$2"
  shift 2
  echo "==> clone ${url} -> ${dir}"
  git clone --depth 1 "$@" "$url" "$dir"
}

# clone_dir <url> <目标目录> [git clone 参数...] <仓库内的子目录>
#
# 有些仓库的包体不在根目录，而是放在某个子目录里（比如 wukongdaily/luci-app-run
# 的包在仓库根目录下的 luci-app-run/），这种不能直接 clone 成目标目录。
# 本函数先整个 clone 到临时目录，再把指定子目录搬到目标位置，最后删掉临时目录。
#
# 例子：
#   clone_dir https://github.com/wukongdaily/luci-app-run.git luci-app-run -b master "/luci-app-run"
#   clone_dir https://github.com/foo/bar.git bar -b main "packages/bar"     # 不带开头的 /
#   clone_dir https://github.com/foo/bar.git bar -b main "/"               # 整个仓库，等于 clone
#
# 子目录参数开头的 "/" 可有可无（写不写都按仓库根目录计算）。
clone_dir() {
  if [ "$#" -lt 3 ]; then
    echo "::error::用法: clone_dir <url> <目标目录> [git clone 参数...] <仓库内子目录>" >&2
    return 1
  fi

  local url="$1" dir="$2"
  shift 2

  # 最后一个参数是仓库内的子目录，它前面剩下的全都是 git clone 的参数（-b / --branch 等）
  local n="$#"
  local subdir="${!n}"
  # 允许 "/luci-app-run"、"luci-app-run/"、"luci-app-run" 三种写法
  local rel="${subdir#/}"
  rel="${rel%/}"

  local tmp=".__tmp_clone_dir__${dir//\//_}"

  echo "==> clone ${url} -> ${dir}（取出子目录 /${rel}）"
  rm -rf "$tmp"

  local rc=0
  if [ "$n" -gt 1 ]; then
    git clone --depth 1 "${@:1:$((n - 1))}" "$url" "$tmp" || rc=$?
  else
    git clone --depth 1 "$url" "$tmp" || rc=$?
  fi
  if [ "$rc" -ne 0 ]; then
    echo "::error::clone 失败: ${url}" >&2
    rm -rf "$tmp"
    return 1
  fi

  local src="$tmp${rel:+/$rel}"
  if [ ! -d "$src" ]; then
    echo "::error::仓库里没有子目录 \"${rel}\"（${url}）" >&2
    echo "       仓库根目录内容：" >&2
    ls -A "$tmp" >&2 || true
    rm -rf "$tmp"
    return 1
  fi

  rm -rf "$dir"
  mv "$src" "$dir"
  rm -rf "$tmp"
}

# echo "==> 删除 feeds 中要被覆盖的插件"
# rm -rf feeds/packages/net/mosdns
# rm -rf feeds/packages/net/{hysteria,ipt2socks,microsocks,naiveproxy,shadowsocks-rust,shadowsocksr-libev,simple-obfs,tcping,v2ray-plugin,xray-plugin,geoview,shadow-tls,smartdns}
# rm -rf feeds/luci/applications/{luci-app-mosdns,luci-app-passwall,luci-app-smartdns}

echo "==> 克隆依赖插件"

mkdir -p package/small
pushd package/small > /dev/null

clone https://github.com/eamonxg/luci-theme-aurora.git luci-theme-aurora -b master
clone https://github.com/eamonxg/luci-app-aurora-config.git luci-app-aurora-config -b master

clone https://github.com/timsaya/luci-app-bandix.git luci-app-bandix -b main
clone https://github.com/timsaya/openwrt-bandix.git openwrt-bandix -b main

clone https://github.com/user-7392/nikki-concord.git luci-app-nikki-concord -b main
clone https://github.com/nikkinikki-org/OpenWrt-nikki.git luci-app-nikki -b main

clone_dir https://github.com/wukongdaily/luci-app-run.git luci-app-run -b master "/luci-app-run"

popd > /dev/null

echo "==> 清理悬空软链（feeds 目录已删除、又没有补回来的那些包）"
if [ -d package/feeds ]; then
  find package/feeds -xtype l -delete
fi
echo "悬空软链数量: $(find package/feeds -xtype l 2>/dev/null | wc -l)"

echo "✅ packages.sh 完成"
