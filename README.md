# dbpadtool

一个基于 Flutter 开发的 Android 数据库管理工具，专为平板横屏设计。支持 MySQL、PostgreSQL、TiDB，提供 SQL 编辑器、结果表格、表结构浏览等功能。

## 功能

- **多数据库支持** — MySQL / PostgreSQL / TiDB
- **连接管理** — 新增、编辑、删除、测试连接，支持 SSL
- **表结构浏览** — 按 Tables / Views / Functions 分类展示
- **多 Tab SQL 编辑器** — 支持多标签切换，语法高亮
- **查询结果表格** — 行号、行选中、双击复制单元格
- **快捷 SQL 生成** — 选中行后一键生成 INSERT / UPDATE / DELETE
- **查询模板** — 保存/加载常用 SQL 模板
- **数据持久化** — 连接配置、查询 Tab、模板均存 SQLite

## 截图

（请补充截图）

## 构建

```bash
# 安装依赖
cd dbpadtool
flutter pub get

# 调试构建
flutter build apk --debug

# 发布构建（需要签名）
# 1. 将 keystore 放在 android/ 下
# 2. 编辑 android/key.properties 填入签名信息
# 3. 运行构建
flutter build apk --release
```

## 签名配置

`android/key.properties`（已 gitignore，需自行创建）：

```properties
storeFile=D:\\path\\to\\your.keystore
storePassword=your_store_password
keyPassword=your_key_password
keyAlias=your_key_alias
```

## 技术栈

- Flutter 3.x / Dart
- Provider 状态管理
- sqflite 本地存储
- mysql1 (MySQL 客户端)
- postgres (PostgreSQL 客户端)

## License

MIT
