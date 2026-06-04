# 会议纪要助手 (MeetingMinutes)

一个功能强大的 macOS 会议纪要应用，支持录音导入、本地语音转写、关键词提取、待办事项识别和项目归档管理。

## 功能特性

- 🎤 **录音导入** - 支持导入 MP3、WAV、M4A 等常见音频格式
- 📝 **本地转写** - 使用 Apple Speech 框架进行离线语音识别
- 🔑 **关键词提取** - 基于 NaturalLanguage 框架智能提取会议关键词
- ✅ **待办事项识别** - 自动从转写文本中识别待办任务、负责人和截止日期
- 📂 **项目归档** - 按项目分类管理会议记录
- 📄 **Markdown 导出** - 一键导出格式精美的 Markdown 会议纪要

## 系统要求

- macOS 14.0 (Sonoma) 或更高版本
- Xcode 15.0 或更高版本

## 快速开始

### 方式一：使用 Xcode 打开（推荐）

1. 双击 `Package.swift` 文件，或在 Xcode 中选择 `File > Open > Package.swift`
2. 等待 Swift Package Manager 解析依赖
3. 选择 `MeetingMinutes` scheme
4. 点击运行按钮 (▶️) 或按 `Cmd + R`

### 方式二：命令行运行

```bash
swift run
```

## 项目结构

```
Sources/MeetingMinutes/
├── Models/
│   └── Meeting.swift          # 数据模型（会议、待办、项目）
├── Services/
│   ├── SpeechRecognitionService.swift  # 语音转写服务
│   ├── NLPService.swift       # 自然语言处理（关键词、待办识别）
│   └── DataManager.swift      # 数据持久化
├── ViewModels/
│   └── AppState.swift         # 应用状态管理
├── Views/
│   ├── ContentView.swift      # 主视图
│   ├── SidebarView.swift      # 侧边栏
│   ├── DetailView.swift       # 详情视图
│   └── Sheets.swift           # 弹窗视图
├── Resources/
│   └── Info.plist             # 应用配置
└── MeetingMinutesApp.swift    # 应用入口
```

## 使用说明

### 1. 创建项目
- 点击左侧边栏的「新建项目」
- 输入项目名称和描述

### 2. 创建会议
- 点击「新建会议」按钮
- 选择所属项目（可选）
- 导入录音文件

### 3. 语音转写
- 导入录音后点击「开始转写」
- 等待转写完成（支持中文）
- 转写完成后自动提取关键词和待办事项

### 4. 编辑会议记录
- 在「转写记录」标签页编辑转写文本
- 添加或删除参会人员
- 关键词会自动高亮显示

### 5. 管理待办事项
- 在「待办事项」标签页查看和编辑任务
- 标记任务完成状态
- 设置负责人和截止日期

### 6. 导出 Markdown
- 点击「导出 Markdown」按钮
- 预览导出内容
- 选择保存位置

## 核心技术

- **SwiftUI** - 现代声明式 UI 框架
- **Speech** - Apple 语音识别框架（支持本地离线识别）
- **NaturalLanguage** - 文本分析和语义处理
- **Combine** - 响应式数据绑定
- **FileManager** - 本地数据持久化

## 隐私说明

- 所有数据均存储在本地 `Documents/MeetingMinutes` 目录
- 语音转写使用本地设备的 Speech 框架，不上传云端
- 不需要网络连接

## 注意事项

1. **首次运行**：首次使用语音转写时会请求权限，请允许
2. **语言支持**：默认使用中文语音识别，如需修改可在 `SpeechRecognitionService.swift` 中调整 locale
3. **音频格式**：建议使用 16kHz 采样率的音频以获得最佳识别效果

## 许可证

MIT License
