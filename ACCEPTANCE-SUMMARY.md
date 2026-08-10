# Iron Secretary 2.1.0 交付验收摘要

验收日期：2026-08-10（Asia/Shanghai）  
目标游戏版本：Hearts of Iron IV 1.19.*  
本机实测版本：Operation Postern 1.19.2.0.a729

## 最终结论

Iron Secretary 2.1.0 已完成静态、策略和真实游戏运行验收，可作为非铁人战局的可安装 MOD 使用。

最关键的铁路目标已在全新 1936 苏联战局中实测成立：积极策略的一次完整巡检同时安排 3 条独立铁路工程和 1 条普通基础设施工程。三条铁路工程真实出现在原版建设面板中，分别占用民厂、可排序、可取消；铁路完工后才执行动态铺轨或升级。

运行日志的核心计数为：

```text
capacity 16, states 602, eligible 398, best 687, threshold 150,
projects 4, rail queued 3, rail threads 3/3, rail completed 0,
diag shared/token/hub/connected/need 547/547/274/270/270
```

截图证据：`docs/evidence/railway-parallel-3-of-3.png`。

## 验收结果

- MOD 结构与脚本检查：通过，14 个 Clausewitz/本地化文件，87 个必需双语键，15 个原版图标引用。
- 建设策略契约测试：56/56 通过。
- 真实隔离启动：通过，地图和 13414 个省份加载完成。
- MOD 相关脚本错误：0 条。
- 铁路并发：积极策略实测 3/3 管线同时存在。
- 普通建设公平性：实测铁路之外仍同时安排列宁格勒基础设施。
- 完工状态转换：实测 `rail completed 1`，随后释放令牌并补入下一条铁路。
- 经济语义：没有额外消费品负担；3400 建造点由真实铁路工程令牌承担。
- 冷却语义：没有铁路全国/州固定冷却；手动巡检为零重启延迟，通过真实容量、空槽、活动工程和单轮互斥保证幂等。
- 取消语义：取消工程不会铺轨，下一轮会释放状态并允许重新规划。

## 能力边界

HOI4 的 Clausewitz 脚本不能创建操作系统线程。这里的“多线程”是由游戏原生建设队列承载的多条持久并行管线，并且铁路预算与普通建设预算相互独立。

1.19 脚本接口没有安全移动玩家既有空军联队、选择空域或点击任务按钮的效果；本 MOD 因而自动准备机场和防空、提供报告，但不会伪称已经替玩家直接部署联队。自动授勋依赖原生系统，完整体验需要 By Blood Alone。

## 交付物

- `Iron-Secretary-2.1.0.zip`：可分发压缩包。
- `Iron-Secretary-2.1.0.sha256.txt`：压缩包 SHA-256 校验值。
- 解压后双击 `INSTALL.bat` 安装，双击 `VERIFY.bat` 自检。
- 完整技术与运行证据见 `docs/VERIFICATION.md`、`docs/TECHNICAL.md` 和 `docs/CONSTRUCTION_AUDIT_2.1.md`。
