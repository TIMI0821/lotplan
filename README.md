# LotPlan · 多期整箱补货优化

[在线模拟器](https://timi0821.github.io/lotplan/) · [性能基准](docs/benchmarks.md) · [三系统 CI](https://github.com/TIMI0821/lotplan/actions/workflows/verify.yml)

打开网页后，关闭第 4 周供货，观察最优成本从 90.00 元变为 103.08 元。切换到「收货频次」并选择「次数与成本」，可查看不同下单次数上限对应的最低成本。可改需求、价格、库存、到货和供货约束，导出 CSV。页面在浏览器内调用由 MoonBit 编译的 JS，数据不提交给服务器。

网页中的「原方案」使用固定订单量，按当前参数复算。若原方案已不可行，改为比较当前最优成本与场景初始最优成本。为控制交互延迟，网页库存与仓容上限设为 5000 件。两组输入直接来自 examples 目录。

为已知逐期需求的单个物料安排到货。供应商有起订量、整箱倍数和每期供货上限，仓库有期末库存上下限。LotPlan 给出全周期最低成本、逐笔账单、单期停单代价和可执行替代方案。核心只依赖 MoonBit 标准库。

**六周纸箱采购示例**（自建算例，金额单位为分）。期初 8 件，第三周停供，末周清仓。原方案和最优方案都买 72 件，差别在于何时买。

| 方案 | 逐周新增到货量 | 采购 | 开单 | 持有 | 合计 |
|---|---|---:|---:|---:|---:|
| 人工基线 | 16, 24, 0, 32, 0, 0 | 8840 | 600 | 456 | 9896 |
| 最低成本 | 40, 0, 0, 32, 0, 0 | 8000 | 400 | 600 | 9000 |
| 第四周也停供 | 36, 12, 0, 0, 24, 0 | 9180 | 600 | 528 | 10308 |

最优方案把第二周的 24 件提前到第一周，采购少花 840，少开一次单节省 200，多付 144 持有费，净省 **896**。若第四周突然停供，需提前两周调整并在第五周补货。

## 从源码运行

使用 [MoonBit 工具链](https://www.moonbitlang.com/download/)。运行 `moon version --all`，确认 `moonc` 至少为 `1.0.0-rc3`。本地复验环境为 Windows、moon 0.1.20261218、moonc v1.0.0-rc3+59b6157b9、Node 24.13、Python 3.14。库支持 wasm-gc、js。命令行仅用 Node，Python 3.10+ 用于独立验证。进入仓库根目录后在 PowerShell 执行

```powershell
moon version --all
moon build --target js --release --deny-warn
$cli = "_build/js/release/build/cmd/lotplan/lotplan.js"
$data = Get-Content -Raw examples/cartons.json
$data | node $cli solve
$data | node $cli evaluate "[16,24,0,32,0,0]"
$data | node $cli analyze
$data | node $cli replan "[null,null,null,0,null,null]"
Get-Content -Raw examples/deliveries.json | node $cli frontier 3
```

Bash 可用 `node _build/js/release/build/cmd/lotplan/lotplan.js analyze < examples/cartons.json`。最后一个小算例展示仓库每多接一次货能节省多少。允许下单 1、2、3 次分别最低花 24、20、18。

## 嵌入 MoonBit

从 [Mooncakes](https://mooncakes.io/docs/TIMI0821/lotplan) 安装 0.1.0，用 `moon add TIMI0821/lotplan`，在 moon.pkg 的 import 块中加入 `"TIMI0821/lotplan" @lp,`。当前可直接运行下方独立调用测试。

```moonbit
fn main {
  let week : @lp.Period = {
    demand: 2, receipts: 0, minimum: 0, limit: 8, pack: 1,
    safety: 0, capacity: 8, price: 3, setup: 5, holding: 1,
  }
  let problem : @lp.Problem = { initial: 0, periods: [week, week] }
  let plan = @lp.solve(problem) catch { _ => abort("invalid example") }
  println(plan.total) // 19
}
```

## 数据与接口约定

输入是 UTF-8 JSON 对象，含期初库存 `initial` 和按时间排序的非空数组 `periods`。所有字段必填，使用非负十进制整数字面量，拒绝重复键、未知键、小数和指数。参见 [完整输入](examples/cartons.json)。

| 每期字段 | 含义 |
|---|---|
| demand / receipts | 当期必须交付的数量 / 已确定且不再计采购成本的外部到货 |
| minimum / pack / limit | 正订单的起订量、整箱倍数、单期上限。允许不订，limit 为 0 表示停供 |
| safety / capacity | 扣除需求后的期末库存闭区间。最后一期两者相等即指定终值 |
| price / setup / holding | 新购单价、正订单固定费、每件期末持有费，最后一期也计费 |

期末 = 期初 + 已定到货 + 新购 − 需求。每期一次决策，新购当期可用。仅约束期末仓容。没有欠交、报废、跨物料共享预算、随机需求或自动计算提前期。采购日与到货日不同的业务需先换算成到货周期。

| API / 命令 | 返回 |
|---|---|
| solve | Plan，含 entries 明细与 total，金额在 JSON 中为十进制字符串 |
| evaluate | 复核等长整数订单数组，逐期重算库存与三类成本 |
| analyze | 基准 plan 和 impacts。skip / buy 分别强制该期停单 / 正采购，其他期自由重排。差额 0 表示存在等价最优解，null 表示无解 |
| replan | 等长数组，null 放开，0 停购，正数锁定该期新购量。已计入 receipts 的货物勿重复锁定 |
| frontier | 给定次数上限 K，按次数递增返回成本严格下降的可行方案。空数组表示预算内无解 |

CLI 成功输出 result，业务错误输出 error 并退出 2。period 从 0 开始，−1 表示整体输入错误。blocked 指首个无法继续的时期，min_opening 与 max_opening 是可达期初库存的两端，中间可能有缺口。输入上限和复杂度见[算法说明](docs/design.md)。

## 本地网页及性能基准

```sh
moon build --target js --release --deny-warn
python tools/site.py
node tools/check_site.mjs
node tools/benchmark.mjs
python -m http.server 8731 --bind 127.0.0.1 --directory _build/site
```

然后访问 http://127.0.0.1:8731/ 。构建脚本只将 HTML、CSS、页面逻辑和带示例的计算引擎写入静态站点目录。不要把整个仓库当作站点根目录。

## 自动验证与部署

GitHub Actions 在 Ubuntu、macOS、Windows 上执行 wasm-gc 与 JS 的检查、发布构建、测试，以及独立穷举、下游调用和网页引擎验证。Ubuntu 和 macOS 另跑 `moon test --target native --release --deny-warn`（需 C 编译器）。Ubuntu 记录性能数据。只有 main 分支的三个系统均通过，才允许部署本次构建的 GitHub Pages 文件。PR 不部署。

## 复验

```powershell
moon fmt --check
foreach ($t in "wasm-gc","js") {
  moon check --target $t --deny-warn
  moon build --target $t --release --deny-warn
  moon test --target $t --deny-warn
}
moon info
python tools/oracle.py
moon update
python tools/consumer.py
```

oracle 穷举六周算例和固定种子 100 组小实例。consumer 在临时工作区解包本地发行 ZIP，接入 moon-mrp 0.3.0，预期打印 `MRP=300 optimized=258`。首次获取该示例依赖需联网。另跑 `python tools/consumer.py --public` 核验注册表版本。

[查重与验收记录](docs/verification.md) · [项目申报说明](docs/proposal.md) · [MIT](LICENSE)
