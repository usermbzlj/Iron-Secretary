# 社区调研记录

实现前检查了社区现有工具及玩家反馈，重点不是复刻，而是识别失败模式：

- [AutoTrade（开源）](https://steamcommunity.com/sharedfiles/filedetails/?id=3615826376)：验证了 `create_import` 可以建立真实路线；评论与说明暴露了性能下降、阈值和路线变化问题。对应源码仅用于理解公开的游戏脚本语法，本项目没有复制其 GPL 代码。
- [Auto Trade for HOI4 1.19](https://steamcommunity.com/sharedfiles/filedetails/?id=3747059757)：展示了当前版本下周度自动贸易和加权出口国的需求；玩家反馈提到路线重复调整和出口国不足后不能补购。
- [Auto-Queue Construction](https://steamcommunity.com/sharedfiles/filedetails/?id=3226201667)：主要解决批量排队，评论中仍有人提出铁路自动化需求。

建设 2.0 又补查了补给社区的常见失效模式：枢纽造价高且不应贴前线，重叠枢纽不能简单叠加吞吐，冗余铁路连接也不等于更高吞吐。参考讨论：

- [Supply and railway levels](https://www.reddit.com/r/hoi4/comments/1t9bq9n/supply_and_railway_levels/)
- [Supply hubs are too expensive](https://www.reddit.com/r/hoi4/comments/1uf7jcu/supply_hubs_are_too_expensive/)
- [NSB supply guide](https://steamcommunity.com/sharedfiles/filedetails/?id=2673163695)

因此 Iron Secretary 采用：只处理玩家国家、周度贸易、月度建设评分、滞回阈值、多出口国补足、秘书订单独立记账，以及对空军脚本边界的明确披露。2.1 进一步采用双预算车道：铁路连接/升级先用独立容量预算补齐持久管线，其他建设再用组合预算全局竞争，解决统一候选池中低价基建长期挤出铁路的问题。

## 2.1 铁路替代方案调研

本轮没有只看效果文档，还反查了原版脚本、Steam/Reddit 讨论与开源大型 MOD：

- 原版多个事件用 `build_railway level = 1` 升级既有路径，证明动态端点可用；但该效果本身仍然瞬时完成。
- [铁路脚本讨论](https://www.reddit.com/r/hoi4modding/comments/1matkfw/) 与 [动态建造讨论](https://www.reddit.com/r/hoi4modding/comments/1cs9e7t/) 的公开方案仍以硬编码路径或即时效果为主，没有暴露“把动态路径作为原生铁路订单排队”的额外接口。
- [Equestria at War](https://github.com/EaW-Team/equestria_dev)、[Kaiserreich](https://github.com/Kaiserreich/Kaiserreich-4) 和 [Expert AI](https://github.com/Kondikka/expertai) 的公开脚本也主要在国策/事件/决议完成时调用 `build_railway`；没有找到可直接复用的动态铁路队列实现。
- 外部伴侣程序可以读取日志或生成静态文件，但若通过屏幕识别代替玩家点击，将脆弱地依赖分辨率、界面缩放和焦点，也无法安全读写运行中存档。因此不把桌面机器人伪装成 MOD 的“多线程”。

最终采用组合架构：自定义州建筑充当真实施工令牌，原生建设系统提供成本、工期、优先级和多项目并行；月度脚本只负责评分、状态机、取消恢复和完工后的路径验收。这是现有接口之外最稳健的可存档方案，同时不要求注入游戏进程或修改可执行文件。
