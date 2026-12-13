# EpicSilent

Windows 批处理脚本，用于 Epic Games Launcher 的静默安装与卸载，支持自定义安装目录。

> 非官方项目，与 Epic Games 无关联。

## 功能
- 静默安装到指定目录，并记录安装位置
- 扫描注册表查找已安装的 Launcher 并卸载
- 安装/卸载日志写入 `%TEMP%\EpicSilent.log`

## 使用
1. 双击运行 `EpicSilent.bat`
2. 选 `1` 安装：拖入安装包路径，输入目标目录
3. 选 `2` 卸载：确认后自动查找并卸载

## 许可证
MIT，见 [LICENSE](LICENSE)。
