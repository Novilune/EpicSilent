# EpicSilent

Windows 批处理脚本，用于 Epic Games Launcher 的静默安装与卸载，支持自定义安装目录。

> 非官方项目，与 Epic Games 无关联。

## 功能

- 静默安装到任意目录
- 扫描注册表定位已安装的 Launcher
- 卸载前关闭启动器，卸载后清理残留
- 日志记录完整执行过程

## 使用

1. 双击运行 `EpicSilent.bat`
2. 选 `1` 安装：拖入安装包路径，输入目标目录
3. 选 `2` 卸载：确认后自动查找并卸载

## 日志

`%LOCALAPPDATA%\EpicSilent\EpicSilent.log`

## 许可证

MIT，见 [LICENSE](LICENSE)。
