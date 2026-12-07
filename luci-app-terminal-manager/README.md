# LuCI Terminal Manager 1.1.0（完整版）

## 功能
- `off`：停止周期采集，保留 ubus 控制接口、设备状态和历史数据。
- `basic`：20 秒周期，仅在线/离线与上下线历史。
- `full`：5 秒周期，在线状态、Wi-Fi 客户端信息、实时速率差分、可选 nlbwmon 累计流量。
- RPC：`devices`、`summary`、`history`、`get_mode`、`set_mode`，对象名保持 `luci.terminal-manager`。
- 扫描在独立后台 worker 中执行，RPC 只读取缓存，避免扫描命令阻塞 LuCI 请求。
- `libubox-lua` 纳入依赖；nlbwmon 不作为强制依赖。

## 编译
将目录 `luci-app-terminal-manager` 放到固件源码的 `package/small/` 下，然后执行：

```sh
make package/small/luci-app-terminal-manager/clean
make package/small/luci-app-terminal-manager/compile V=s
```

## 注意
本源码按 OpenWrt/LEDE package.mk 方式组织。当前交付仅完成静态结构检查与 JS 语法检查；尚未在你的 `/home/builder/ld` 工具链中实际编译或在路由器上运行验证。Wi-Fi 信号字段依赖目标设备 hostapd `get_clients` 返回的数据格式；不同驱动/hostapd 版本可能不提供 RSSI/频段字段。nlbwmon 累计流量仅在安装并启用对应组件且 `nlbw -c json` 可用时显示。随机 MAC 无可靠跨会话唯一标识，不能安全地自动合并为同一物理设备。
