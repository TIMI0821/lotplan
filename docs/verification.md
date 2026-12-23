# 查重与验收记录

## 2026-12-23 生态核查

执行 moon update 后，运行 `python tools/registry.py` 检索 [Mooncakes](https://mooncakes.io/) 本地索引 4697 个文件。脚本按名称、描述、关键词搜索各历史版本，每个模块输出最新命中项。人工阅读下列三个发行包的 README 与公开接口。

| 模块 | 已有能力 | 本库新增或衔接 |
|---|---|---|
| [sun-zhao12/moon-mrp 0.3.0](https://mooncakes.io/docs/sun-zhao12/moon-mrp) MIT | plan 和 LotRule 支持多层需求、MinimumMultiple、PeriodOrder、MinMax 等规则 | 读取 Bucket.gross 与 scheduled，给定每期价格及费用后全期联合优化。不能再将 planned_receipt 作为固定到货重复计入 |
| [Novanke/benchkitmap 0.2.3](https://mooncakes.io/docs/Novanke/benchkitmap) Apache-2.0 | recommend_purchase 按短缺数和 PackOption 选择包装，project_after_purchase 检查套件 | LotPlan 使用逐期库存守恒，计算未来需求、停供和持有费共同决定的采购时点 |
| [3smallpig/mooncutstock 0.1.2](https://mooncakes.io/docs/3smallpig/mooncutstock) MIT | solve 和 cutting_map 处理切割、锯缝与余料 | LotPlan 决策变量是时间序列订单，输出逐期账单和下单次数前沿 |

未发现这三个包直接提供相同任务的接口。索引元数据可能不完整，未逐一审计全站源码，发布前应重新筛查。上一期本地项目 jsonspine 处理 JSON 编辑，本期没有复用其实现或成果。

## 交付证据

| 承诺 | 实现 | 验证 |
|---|---|---|
| 最低成本与锁单 | solve.mbt、audit.mbt | solve_wbtest、audit_wbtest 及 README 六周订单 |
| 停单与强制采购 | analysis.mbt | analysis_wbtest、tools/oracle.py 分组穷举 |
| 次数约束 | frontier.mbt | frontier_wbtest、examples/deliveries.json、独立穷举 |
| 非法数据、金额精度、状态预算 | model.mbt、exchange.mbt | boundaries_wbtest、model_wbtest、exchange_wbtest |
| 独立项目 | tools/consumer.py、examples/mrp.mbt.in | 本地 ZIP + moon-mrp 0.3.0，逐期订单 12、8 对照集中到货 20、0，成本 300 与 258 |

独立 oracle 直接枚举每期所有合法订货量的笛卡尔积，按库存守恒过滤，再按停单、正单和次数分组，不调用求解器内部函数。固定种子 20261223 的 100 组中 52 组可行、48 组无解，另测六周样例。小规模穷举不能代替一般证明，见 [算法说明](design.md)。

## 来源与责任

代码、中文材料、自建业务算例、测试及工作流由 Codex 按参赛者需求生成和验证。参赛者提交前应审阅、理解并能维护实现，如实披露 AI 参与。无第三方算法源码移植。核心使用工具链自带 [moonbitlang/core](https://github.com/moonbitlang/core)；Node 宿主只读标准输入、参数并设置退出状态。Python 标准库负责验证。moon-mrp 仅供独立调用示例，未打包其源码。其余对照项目仅供调研。

## 公开交付待办

按[十二月官网](https://moonbitlang.github.io/Hackathon2026/)和本地 11 月 7 日自查表分开核验。官网要求公开可追踪开发，已有本地历史无法证明此前公开持续开发。截止时间、当期提交门槛和补充要求以赛事通知为准。

- 核对 Git 作者、账号、模块名和拟用仓库地址。创建公开仓库后补 moon.mod 的 repository、申报地址和实际贡献说明。尽早公开，保留后续真实提交、问题记录与更新。
- 核验默认分支最新 Actions 的检查、构建、测试与示例，保存运行链接。当前配置使用稳定版，升级可能改变格式化或接口文件。
- 使用所属账号发布 Mooncakes 0.1.0，在新环境运行 moon update 和 python tools/consumer.py --public，核对解析版本，再记录公开包、标签与提交。当前 ZIP 仅供本地验证。
- 完成飞书报名、加入赛事交流群并按要求修改昵称，使用报名 GitHub 账号登录 MoonBit365。
