const $ = (id) => document.getElementById(id);
const money = (cents) => (Number(cents) / 100).toFixed(2);
const sum = (items, key) => items.reduce((s, e) => s + Number(e[key]), 0);
const cost = (e) => Number(e.purchase) + Number(e.setup) + Number(e.holding);
const labels = {
  initial: "期初库存",
  pack: "整箱倍数",
  setup: "每单固定费",
  holding: "持有费 / 件",
  demand: "需求",
  price: "单价",
  receipts: "已定到货",
  minimum: "起订量",
  limit: "供货上限",
  safety: "安全库存",
  capacity: "期末仓容",
};
const globals = ["initial", "pack", "setup", "holding"];
const local = ["receipts", "minimum", "limit", "safety", "capacity"];
const manual = { cartons: [16, 24, 0, 32, 0, 0], deliveries: [6, 0, 0] };
let current,
  csv,
  curve = false;
const week = (i) => "W" + String(i + 1).padStart(2, "0");
function field(k, v, i = "") {
  const max = ["price", "setup", "holding"].includes(k) ? 100000000 : 1000000;
  const label = (i === "" ? "" : "第" + (i + 1) + "周") + labels[k];
  return `<input id="${k}${i}" type="number" inputmode="numeric" aria-label="${label}" title="${label}" min="${k === "pack" ? 1 : 0}" max="${max}" required step="1" value="${v}">`;
}
function reset() {
  const example = window.samples[$("scenario").value];
  $("params").innerHTML = globals
    .map(
      (k, i) =>
        `<label>${labels[k]}<div class="field">${field(k, i ? example.periods[0][k] : example.initial)}<span>${i < 2 ? "件" : "分"}</span></div></label>`,
    )
    .join("");
  $("weeks").innerHTML = example.periods
    .map(
      (p, i) =>
        `<div class="row"><span class="week">${week(i)}</span>${field("demand", p.demand, i)}${field("price", p.price, i)}<button class="toggle" role="switch" aria-label="第${i + 1}周供货" id="open${i}" aria-checked="${p.limit > 0}"></button></div>`,
    )
    .join("");
  $("extra").innerHTML = example.periods
    .map(
      (p, i) =>
        `<div class="limits"><span>${i + 1}</span>${local.map((k) => field(k, k === "limit" && !p.limit ? Math.max(...example.periods.map((x) => x.limit)) : p[k], i)).join("")}</div>`,
    )
    .join("");
  for (const b of document.querySelectorAll(".toggle"))
    b.onclick = () => {
      b.setAttribute("aria-checked", b.getAttribute("aria-checked") !== "true");
      update();
    };
  update();
}
function read() {
  const invalid = document.querySelector("aside input:invalid");
  if (invalid)
    throw Error(
      invalid.title +
        "需填写 " +
        invalid.min +
        " 至 " +
        invalid.max +
        " 之间的整数。",
    );
  const problem = { initial: $("initial").valueAsNumber, periods: [] };
  const n = $("weeks").children.length;
  for (let i = 0; i < n; i++) {
    const p = {};
    for (const k of globals.slice(1)) p[k] = $(k).valueAsNumber;
    for (const k of ["demand", "price", ...local])
      p[k] = $(k + i).valueAsNumber;
    if ($("open" + i).getAttribute("aria-checked") === "false") p.limit = 0;
    if (p.safety > p.capacity)
      throw Error(week(i) + " 安全库存超过期末仓容，请检查库存约束。");
    problem.periods.push(p);
  }
  // Keep the interactive example responsive even on mobile devices.
  if (
    Math.max(problem.initial, ...problem.periods.map((p) => p.capacity)) > 5000
  )
    throw Error(
      "在线示例的库存和仓容上限为 5000 件。更大的计划请使用命令行工具。",
    );
  return problem;
}
function update() {
  current = null;
  document.querySelector(".jump").textContent = "查看结果 ↓";
  $("export").disabled = true;
  try {
    const problem = read(),
      periods = problem.periods,
      input = JSON.stringify(problem);
    const run = (mode, arg = "") =>
      JSON.parse(globalThis.lotplanRequest(input, mode, arg));
    const a = run("analyze");
    if (a.error === "blocked")
      throw Error(
        week(a.period) +
          " 无可行方案。可达期初库存范围为 " +
          a.min_opening +
          " 至 " +
          a.max_opening +
          " 件。请检查供货开关、需求、整箱倍数和库存约束。",
      );
    if (a.error) throw Error(a.message);
    const { plan, impacts } = a.result;
    const entries = plan.entries;
    const baseline = manual[$("scenario").value];
    const before = run("evaluate", JSON.stringify(baseline)).result;
    const sample = window.samples[$("scenario").value];
    const reference = JSON.parse(
      globalThis.lotplanRequest(JSON.stringify(sample), "solve", ""),
    ).result;
    const frontier = run("frontier", String(periods.length)).result;
    const count = entries.filter((e) => e.order > 0).length;
    const metric = (name, value, descr) =>
      `<div class="metric">${name}<strong>${value}</strong>${descr}</div>`;
    const saved = before ? Number(before.total) - Number(plan.total) : 0;
    $("metrics").innerHTML =
      metric(
        "最优总成本",
        "¥" + money(plan.total),
        before ? "原方案 ¥" + money(before.total) : "原方案不可行",
      ) +
      metric(
        "采购总量",
        sum(entries, "order") + "<small>件</small>",
        count + " 次下单 · " + periods.length + " 周",
      ) +
      (before
        ? metric(
            "节省金额",
            "¥" + money(saved),
            "<em>节省 " +
              ((100 * saved) / (Number(before.total) || 1)).toFixed(2) +
              "%</em>",
          )
        : metric(
            "较初始最优成本",
            (Number(plan.total) > Number(reference.total) ? "+" : "") +
              money(plan.total - reference.total) +
              "<small>元</small>",
            "初始 ¥" + money(reference.total),
          ));
    const rows = entries.map((e, i) => [
      week(i),
      e.opening,
      periods[i].receipts,
      e.order,
      periods[i].demand,
      e.closing,
      money(cost(e)),
      impacts[i].skip === null
        ? "无解"
        : impacts[i].skip === "0"
          ? "0.00"
          : "+" + money(impacts[i].skip),
    ]);
    $("detail").innerHTML = rows
      .map(
        (r) =>
          "<tr>" +
          r
            .map(
              (v, j) =>
                "<td>" + (j === 3 && v ? "<b>" + v + "</b>" : v) + "</td>",
            )
            .join("") +
          "</tr>",
      )
      .join("");
    $("costs").innerHTML = ["采购费", "开单费", "持有费"]
      .map(
        (k, i) =>
          "<span>" +
          k +
          " ¥" +
          money(sum(entries, ["purchase", "setup", "holding"][i])) +
          "</span>",
      )
      .join("");
    csv = [
      [
        "周期",
        "期初",
        "已定到货",
        "新购",
        "需求",
        "期末",
        "本周成本(元)",
        "停购增量(元)",
      ],
      ...rows,
    ]
      .map((r) => r.join(","))
      .join("\r\n");
    current = { entries, periods, frontier, baseline, impacts };
    $("results").hidden = false;
    $("error").hidden = true;
    $("status").textContent = "已实时计算";
    $("status").classList.remove("bad");
    $("export").disabled = false;
    draw();
  } catch (e) {
    document.querySelector(".jump").textContent = "查看问题 ↓";
    $("status").classList.add("bad");
    $("status").textContent = "请检查输入";
    $("results").hidden = true;
    $("error").hidden = false;
    $("error").textContent = e.message;
  }
}
function draw() {
  if (!current) return;
  const { entries, periods, frontier, baseline, impacts } = current;
  $("trend").setAttribute("aria-pressed", !curve);
  $("curve").setAttribute("aria-pressed", curve);
  $("chartTitle").textContent = curve ? "下单次数与成本" : "采购与库存";
  $("legend").innerHTML = curve
    ? '<span><i class="path"></i>最低总成本（元）</span>'
    : '<span><i></i>新购量</span><span><i class="grey"></i>需求量</span><span><i class="path"></i>期末库存</span>单位：件';
  const box = $("chart"),
    w = box.clientWidth,
    h = box.clientHeight;
  const values = entries.map((e, i) => {
    const choice = frontier.filter((c) => c.count <= i + 1).at(-1);
    return curve
      ? choice
        ? Number(choice.plan.total) / 100
        : null
      : e.closing;
  });
  const hi = curve
    ? Math.max(...values)
    : Math.max(
        ...values,
        ...entries.map((e) => e.order),
        ...periods.map((p) => p.demand),
      );
  const lo = curve ? Math.min(...values.filter((v) => v !== null)) : 0;
  const step = curve
    ? Math.max(0.01, Math.ceil(((hi - lo) * 100) / 4) / 100)
    : Math.max(1, Math.ceil(hi / 4));
  const floor = curve ? Math.max(0, lo - step) : 0;
  const left = curve ? 65 : 36,
    base = h - 32,
    top = 20,
    n = entries.length,
    gap = (w - left - 8) / n;
  const x = (i) => left + gap * (i + 0.5),
    y = (v) => base - ((base - top) * (v - floor)) / (step * (curve ? 5 : 4));
  const txt = (a, b, t, anchor = "middle", cls = "") =>
    `<text x="${a}" y="${b}" class="${cls}" text-anchor="${anchor}">${t}</text>`;
  let svg = "";
  for (let j = 0; j <= (curve ? 5 : 4); j++) {
    const v = floor + j * step,
      cy = y(v);
    svg +=
      `<path d="M${left} ${cy}H${w - 4}" stroke="#e5e9ea" stroke-dasharray="4 4"/>` +
      txt(left - 8, cy + 4, curve ? v.toFixed(2) : v, "end");
  }
  const points = [];
  const bar = Math.min(34, gap * 0.31);
  entries.forEach((e, i) => {
    svg += txt(x(i), h - 9, curve ? i + 1 + " 次" : week(i));
    if (!curve) {
      [e.order, periods[i].demand].forEach((v, j) => {
        const bx = x(i) + (j ? 2 : -bar - 2);
        svg += `<rect x="${bx}" y="${y(v)}" width="${bar}" height="${base - y(v)}" rx="3" fill="${j ? "#d6dfdf" : "#f56931"}"/>`;
        if (!j && v) svg += txt(bx + bar / 2, y(v) - 6, v, "middle", "val");
      });
    }
    if (values[i] !== null) points.push([x(i), y(values[i])]);
    else svg += txt(x(i), base - 12, "无解");
  });
  svg += `<polyline points="${points.join(" ")}" stroke="#173e45" stroke-width="2.5" stroke-linejoin="round" fill="none"/>`;
  for (const [cx, cy] of points)
    svg += `<circle cx="${cx}" cy="${cy}" r="4.5" fill="white" stroke="#173e45" stroke-width="2.5"/>`;
  const info = entries.map((e, i) =>
    curve
      ? "最多下单 " +
        (i + 1) +
        " 次：" +
        (values[i] === null ? "无可行方案" : "最低 ¥" + values[i].toFixed(2))
      : week(i) +
        " · 新购 " +
        e.order +
        " 件，需求 " +
        periods[i].demand +
        " 件，期末 " +
        e.closing +
        " 件。停购" +
        (impacts[i].skip === null
          ? "后无解"
          : "将增加 ¥" + money(impacts[i].skip)) +
        "。",
  );
  info.forEach(
    (v, i) =>
      (svg += `<rect class="zone" tabindex="0" aria-label="${v}" x="${left + gap * i}" width="${gap}" height="${h}"/>`),
  );
  box.innerHTML = '<svg role="group" aria-label="逐周数据图">' + svg + "</svg>";
  const original = curve
    ? "成本下降的方案：" +
      frontier.map((c) => c.count + " 次 ¥" + money(c.plan.total)).join("，")
    : "原方案每周采购 " +
      baseline.join("、") +
      " 件。停购增量按其他周可重新安排计算。";
  const note = $("note");
  note.textContent = original;
  box.querySelectorAll(".zone").forEach((z, i) => {
    z.onpointerenter =
      z.onfocus =
      z.onclick =
        () => (note.textContent = info[i]);
    z.onpointerleave = z.onblur = () => (note.textContent = original);
  });
}
$("scenario").onchange = $("reset").onclick = () => {
  curve = false;
  reset();
};
$("curve").onclick = () => {
  curve = true;
  draw();
};
$("trend").onclick = () => {
  curve = false;
  draw();
};
$("export").onclick = () => {
  const link = document.createElement("a");
  link.href = URL.createObjectURL(
    new Blob(["\ufeff", csv], { type: "text/csv;charset=utf-8" }),
  );
  link.download = "lotplan-" + $("scenario").value + ".csv";
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 1000);
};
document.querySelector("aside").addEventListener("input", update);
new ResizeObserver(draw).observe($("chart"));
reset();
