# Iron Secretary · 战时智能秘书

![版本](https://img.shields.io/badge/%E7%89%88%E6%9C%AC-2.1.0-blue)
![游戏版本](https://img.shields.io/badge/HOI4-1.19.*-green)
![许可证](https://img.shields.io/badge/%E8%AE%B8%E5%8F%AF%E8%AF%81-MIT-orange)
![语言](https://img.shields.io/badge/%E6%9C%AC%E5%9C%B0%E5%8C%96-%E4%B8%AD%E6%96%87%20%2F%20English-red)

面向《钢铁雄心 IV》（Hearts of Iron IV）1.19.* 的低打扰自动化 MOD。目标不是替玩家打仗，而是接管反复打开菜单、检查数字、排后勤工程的参谋工作，让玩家把注意力留给战役规划。

![积极策略下三条铁路与一条基础设施同时排队](docs/evidence/railway-parallel-3-of-3.png)

## 功能特性

- **自动贸易**：每周检查钢、铝、钨、铬、橡胶、石油，创建游戏中的真实进口路线；优先附庸、同阵营、邻国和友好国家。
- **稳定而克制**：提供 0 / 8 / 16 三档资源缓冲，使用滞回区间避免路线反复开关；每种资源最多自动购买 64 单位。
- **尊重手工贸易**：只记录和清理秘书处自己创建的出口国与采购量，计算缺口时保留玩家其他进口的影响。
- **建设总监**：每月巡检一次。先验收已完工的铁路工程，再用铁路专用的预算补齐铁路；补给枢纽、基建、机场、防空、民厂、军厂和炼油厂用另一份预算，所以铁路不会被便宜的基建长期挤出队列。
- **铁路按真实工程施工**：秘书处会在建设队列里排入名为“铁路工程队”的项目，占用民厂、享受原版施工加成、可调优先级、可取消，完工后才铺设或升级铁路。谨慎/标准/积极策略最多同时修 1/2/3 条。实机验收中，积极策略一次巡检同时排入了 3 条铁路和 1 条基础设施（上图，记录见 [docs/VERIFICATION.md](docs/VERIFICATION.md)）。
- **战线纵深与防浪费**：区分直接接敌州、战线后一层和安全腹地；枢纽与机场只建在后方，工业只建在安全核心州；所有排队建筑先检查空槽。
- **昂贵工程护栏**：标准策略至少需要 10 座新项目可用民厂；补给枢纽有年度冷却和 4 个自动建设上限，炼油厂需要连续两轮燃油危机且最多 3 个。
- **自动授勋**：启用原生自动授勋概率和较低授勋成本，附带四种强度克制的通用勋章。
- **空军部署保障**：机场只规划在战线后一层，防空响应近期战略轰炸；明确不伪造引擎不支持的联队调动。
- **智能工业**：和平早期或民厂比例不足时偏好民厂，战争或完成积累后偏好军厂；炼油厂只响应持续燃油危机。
- **模块化与可解释**：贸易、后勤、授勋、空军保障、工业和报告均可独立开关；工作台显示上轮是否执行、产能、项目、州、评分、火车/卡车库存与需求。
- **后台性能控制**：只处理人类国家；贸易按周、统一州扫描按月，不做每日全球全量扫描。

## 安装

### 方式一：发行压缩包（推荐）

1. 下载并解压发行压缩包；
2. 双击 `INSTALL.bat`。安装器会：
   - 把 `iron_secretary` 安装到 `Documents\Paradox Interactive\Hearts of Iron IV\mod`；
   - 写入启动器需要的 `iron_secretary.mod`；
   - 若已安装旧版，先移动到带时间戳的可恢复备份，不直接删除。
3. 打开 Paradox Launcher，在播放集中勾选 **Iron Secretary - 战时智能秘书**。

### 方式二：从源码安装

克隆本仓库后，把 `iron_secretary/` 文件夹与 `iron_secretary.mod` 复制到 `Documents\Paradox Interactive\Hearts of Iron IV\mod\`，然后在启动器播放集中启用。

## 游戏内使用

1. 开始或载入任意非铁人存档。
2. 打开“决议”界面，找到 **智能秘书处**。
3. 点击 **组建智能秘书处**。推荐配置会同时启用标准贸易、标准建设、授勋、空军保障和智能工业。
4. 按需要选择贸易缓冲与后勤策略。工程报告默认关闭，避免弹窗打断作战。
5. 点击 **查看秘书工作台** 可以检查上轮建设理由和所有关键输入；这是判断系统是否值得继续授权的主要入口。

## 策略说明

| 策略 | 行为 |
|---|---|
| 贸易：零缓冲 | 只覆盖真实赤字，节省民用工厂 |
| 贸易：标准缓冲 | 目标余额 8，适合大多数国家 |
| 贸易：战时储备 | 目标余额 16，适合高强度生产 |
| 建设：谨慎 | 至少 15 座新项目可用民厂；铁路预算 1、通用预算 1；分数 >260；并行铁路 1 条、干线目标 2 级；自动枢纽上限 2 |
| 建设：标准 | 10/25 座对应铁路预算 1/2、通用预算 1/2；分数 >210；并行铁路 2 条、干线目标 3 级；自动枢纽上限 4 |
| 建设：积极 | 5/15/30 座对应铁路预算 1/2/3、通用预算 1/2/3；分数 >150；并行铁路 3 条、干线目标 4 级；自动枢纽上限 6 |

## 重要边界

- HOI4 1.19 的脚本接口没有运行时移动玩家现有空军联队、设置空域任务或点击任务按钮的效果。MOD 因此自动准备机场和防空，并报告推荐方向；不会假装执行引擎不支持的联队命令。
- HOI4 的 Clausewitz 脚本由游戏统一调度，MOD 不能创建操作系统工作线程。2.1 的“并行”是多条互不阻塞的持久工程管线：铁路拥有独立容量预算，其他建设拥有单独组合预算，各州在真实建设队列中独立施工和验收；贸易仍按周、建设按月运行，彼此不会等待一个固定铁路冷却。
- 引擎公开的 `build_railway` 仍是即时路径效果，也没有公开“动态路径进入原生铁路施工队列”的接口。2.1 用自定义建设令牌承担真实成本和工期，令牌完工后才调用路径效果；因此取消工程不会铺轨，也不再需要虚假的 3% 消费品负担或 120 天全局冷却。
- 引擎没有公开可供脚本读取的“某州实际补给缺口”数值。建设总监以战线纵深、师密度、既有节点/铁路和全国火车/卡车缺口做代理信号；这比 1.0 的单州分数可靠，但不是神谕。完整审计见 [docs/CONSTRUCTION_AUDIT_2.1.md](docs/CONSTRUCTION_AUDIT_2.1.md)。
- 自动授勋依赖原生勋章系统；完整体验需要 **By Blood Alone**。没有该 DLC 时，其他模块仍可工作。
- 该 MOD 会改变游戏状态，因此不支持成就。建议在长期战局启用前保留存档备份。
- 停用贸易模块会撤销秘书处记录的路线；如果玩家恰好向同一出口国手动加购同种资源，游戏会把它们合并，清理时该合并路线也可能被重置。

## 卸载

双击 `UNINSTALL.bat`，按提示输入大写的 `YES` 确认（输入别的内容会取消，什么都不删）。确认后只会删除 `mod\iron_secretary` 和 `mod\iron_secretary.mod`。安装器留下的带时间戳备份不会自动删除。

存档还要继续玩的话，卸载前先在游戏里点 **撤销智能秘书授权**，让它清理自己记录的进口路线，再保存并退出。已经排队的建筑、已铺好的铁路和已授予的勋章属于存档内容，删除 MOD 不会让它们回滚。详见 [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md)。

## 故障排查

- **启动器中看不到**：重新运行 `INSTALL.bat`，然后完全退出并重开 Paradox Launcher。
- **决议分类不出现**：确认播放集勾选本 MOD；分类只对人类控制国家显示。
- **贸易没有变化**：秘书只在余额低于目标或自己管理的路线明显过量时重算；也可能没有能提供至少 8 单位资源的非敌对出口国。
- **工程没有变化**：查看工作台。系统会明确显示是“产能低于策略门槛”还是“没有候选达到安全分数”；这两种情况都会故意保持队列不变。铁路工程还会显示当前管线数和上轮验收/取消数。
- **兼容性问题**：先只启用本 MOD 测试。它不使用 `replace_path`，通常能与界面、地图和国策 MOD 共存，但其他 MOD 若重写通用 on_action 或决议系统仍可能冲突。

## 仓库结构

```text
iron_secretary/              MOD 本体（descriptor.mod 在内）
  common/                    决议、建筑、脚本效果、本地化脚本等 Clausewitz 脚本
  events/                    事件定义
  localisation/              中英文本地化（UTF-8 BOM）
docs/                        技术设计、建设审计、兼容性、验收报告与实机证据
tools/                       静态验证器与建设策略契约测试（PowerShell）
INSTALL.bat / Install.ps1    安全安装器（旧版自动备份、可回滚）
UNINSTALL.bat / Uninstall.ps1 卸载器（仅删除本 MOD，保留备份）
VERIFY.bat                   一键运行静态验证
```

## 开发与验证

```powershell
# 静态结构、本地化与关键契约验证
.\VERIFY.bat

# 游戏不在默认位置时，直接运行验证器并指定游戏目录
powershell -ExecutionPolicy Bypass -File tools\validate_mod.ps1 -GameRoot "<游戏安装目录>"

# 建设策略契约测试（56 项，纯文本检查，不需要游戏）
powershell -ExecutionPolicy Bypass -File tools\test_construction_policy.ps1
```

验证器默认到 `D:\SteamLibrary\steamapps\common\Hearts of Iron IV` 找游戏。找不到时不会报错，只是跳过“对照游戏自带接口文档和图标”这部分检查，其余照常进行。`VERIFY.bat` 不接收参数，要换游戏目录请用上面第二条命令。

## 文档在哪

| 想知道什么 | 看哪份 |
|---|---|
| 这一版能不能放心用、验收结论 | [ACCEPTANCE-SUMMARY.md](ACCEPTANCE-SUMMARY.md) |
| 验收是怎么做的、实机运行记录 | [docs/VERIFICATION.md](docs/VERIFICATION.md)，日志摘录在 [docs/evidence/](docs/evidence/) |
| 和其他 MOD、DLC 是否兼容，对性能的影响 | [docs/COMPATIBILITY.md](docs/COMPATIBILITY.md) |
| 各模块内部怎么运作 | [docs/TECHNICAL.md](docs/TECHNICAL.md) |
| 2.1 的铁路为什么这样设计 | [docs/CONSTRUCTION_AUDIT_2.1.md](docs/CONSTRUCTION_AUDIT_2.1.md) |
| 2.0 的建设总监为什么重写（历史记录） | [docs/CONSTRUCTION_AUDIT_2.0.md](docs/CONSTRUCTION_AUDIT_2.0.md) |
| 动手前参考过哪些同类 MOD | [docs/RESEARCH.md](docs/RESEARCH.md) |
| 各版本改了什么 | [CHANGELOG.md](CHANGELOG.md) |
| 仓库里每个文件的 SHA-256 校验值 | [MANIFEST.sha256.txt](MANIFEST.sha256.txt) |

---

## English Summary

**Iron Secretary** is a low-intrusion staff-automation mod for *Hearts of Iron IV* 1.19.*. It does not fight your wars — it takes over the repetitive staff work of checking menus, numbers and logistics queues so you can focus on campaign planning.

- **Auto-trade**: weekly real import routes for steel, aluminium, tungsten, chromium, rubber and oil, with 0/8/16 buffer targets, hysteresis to avoid route flapping, and bookkeeping that never touches your manual trades.
- **Construction Director 2.1**: a monthly director with separate capacity budgets for railways vs. everything else. Railways are built through real, cancellable "railway engineering" projects that occupy civilian factories and only lay track on completion — up to 1/2/3 parallel pipelines under cautious/standard/aggressive policies.
- **Front-aware safety**: supply hubs and airfields only behind the front line, industry only in safe core states, free-slot checks and hard caps on expensive projects.
- **Supporting modules**: native auto-medals (full experience requires *By Blood Alone*), rear-echelon airbase/AA preparation, and smart civilian/military industry balancing.
- **Explainable**: an in-game workbench shows last-cycle capacity, scores, states and reasons; every module can be toggled independently.

The mod is fully localised in Simplified Chinese and English. It only processes human-controlled countries, runs trade weekly and construction monthly, and changes game state (no achievements). See the documents above for full technical notes — most are written in Chinese.

## 许可证

[MIT](LICENSE) © 2026 Iron Secretary contributors
