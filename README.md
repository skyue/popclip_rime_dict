# 五笔词库管理 (PopClip Extension)

PopClip 插件，用于管理 Rime 输入法五笔词库。选中词组后即可快速添加、置顶或删除。

## 安装

1. 从 [Releases](../../releases) 下载 `wubi-manager.popclipextz`
2. 双击安装，或放入 `~/Library/Application Support/PopClip/Extensions/`

## 使用

1. 在任意文本中**选中词组**
2. 点击 PopClip 弹窗中的 `ㄓ` 按钮
3. 根据提示操作：
   - **词组不存在** → 输入五笔编码，自动添加到词库并置顶
   - **词组已存在** → 选择置顶或删除

## 配置

在 PopClip 偏好设置中点击插件齿轮图标，可自定义：

- **词库文件路径** — Rime 词库 `.dict.yaml` 文件
- **备份目录** — 修改词库前的备份位置

## 构建

```bash
./build.sh
```

生成 `wubi-manager.popclipextz`，可直接分发安装。

## 许可

[MIT](LICENSE.md)
