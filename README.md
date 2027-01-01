## License

[MIT](https://github.com/P3TERX/Actions-OpenWrt/blob/main/LICENSE) © [**P3TERX**](https://p3terx.com)   
[**作者源仓库 Actions-OpenWrt**](https://github.com/P3TERX/Actions-OpenWrt)


## 📢ip地址：192.168.10.1<br>
## 编译计划

| 北京时间 | 平台 | workflow | 源码分支 | 编译方式 |
| --- | --- | --- | --- | --- |
| 周日 03:00 | X86-64 | `X86-64.yml` | openwrt-25.12 | single |
| 周日 12:00 | — | `Auto-Clean.yml`（清理 Release/流水线记录） | — | — |

`master-X86-64.yml` 只能手动触发，走 `staged` 分步编译（工具链/内核/插件/固件分开编，中间清磁盘），更省空间、总时长更长。

---

## 目录结构

| 文件夹 | 用途 |
| --- | --- |
| `.github/workflows/build.yml` | **唯一一份编译流程**（reusable workflow），x86-64 专用 |
| `.github/workflows/X86-64.yml` | 定时触发（openwrt-25.12 分支） |
| `.github/workflows/master-X86-64.yml` | 手动触发（master 分支，分步编译） |
| `configs/Target-X86.txt` | x86-64 平台配置 |
| `configs/Packages.txt` | 插件配置 |
| `configs/Packages-storage.txt` | 存储相关内核模块（SATA/NVMe/USB 存储、exFAT/NTFS），备用模板 |
| `files/etc` | 随固件下发的内置配置（含自定义 apk 源与公钥） |
| `patches/rust` | 覆盖 feeds 里的 rust 包（1.98.1 + 本地补丁） |
| `scripts/` | 各个构建阶段的脚本，全部约定"在 openwrt 源码根目录执行" |
| `scripts/version-probe.sh` | 提取数字版本 / `SNAPSHOT` + 探测 ADB 索引的函数库 |
| `scripts/custom-repos.sh` | 按源码分支探测动态版本源，注入 `/etc/apk/repositories.d/customfeeds.list` 与 `/etc/apk/keys/*.pem` |

---

# Actions-OpenWrt

[![LICENSE](https://img.shields.io/github/license/mashape/apistatus.svg?style=flat-square&label=LICENSE)](https://github.com/P3TERX/Actions-OpenWrt/blob/master/LICENSE)
![GitHub Stars](https://img.shields.io/github/stars/P3TERX/Actions-OpenWrt.svg?style=flat-square&label=Stars&logo=github)
![GitHub Forks](https://img.shields.io/github/forks/P3TERX/Actions-OpenWrt.svg?style=flat-square&label=Forks&logo=github)

A template for building OpenWrt with GitHub Actions


## Credits

- [Microsoft Azure](https://azure.microsoft.com)
- [GitHub Actions](https://github.com/features/actions)
- [OpenWrt](https://github.com/openwrt/openwrt)
- [Lean's OpenWrt](https://github.com/coolsnowwolf/lede)
- [tmate](https://github.com/tmate-io/tmate)
- [mxschmitt/action-tmate](https://github.com/mxschmitt/action-tmate)
- [csexton/debugger-action](https://github.com/csexton/debugger-action)
- [Cowtransfer](https://cowtransfer.com)
- [WeTransfer](https://wetransfer.com/)
- [Mikubill/transfer](https://github.com/Mikubill/transfer)
- [actions/upload-artifact](https://github.com/actions/upload-artifact)
- [softprops/action-gh-release](https://github.com/softprops/action-gh-release)
- [Mattraks/delete-workflow-runs](https://github.com/Mattraks/delete-workflow-runs)
- [dev-drprasad/delete-older-releases](https://github.com/dev-drprasad/delete-older-releases)
- [peter-evans/repository-dispatch](https://github.com/peter-evans/repository-dispatch)

#### Related Repositories（部分代码灵感来源，感谢~）

- [VIKINGYFY/OpenWRT-CI](https://github.com/VIKINGYFY/OpenWRT-CI)
- [smallprogram/OpenWrtAction](https://github.com/smallprogram/OpenWrtAction)
- [zzcabc/OpenWrt_Action](https://github.com/zzcabc/OpenWrt_Action)
- [WYC-2020/Actions-OpenWrt](https://github.com/WYC-2020/Actions-OpenWrt)
- [mingxiaoyu/R1-Plus-LTS](https://github.com/mingxiaoyu/R1-Plus-LTS)
- [SuLingGG/OpenWrt-Rpi](https://github.com/SuLingGG/OpenWrt-Rpi)

