<template>
    <div class="a4-sheet" v-loading="loading">
        <!-- 页眉 -->
        <div class="sheet-header">
            <div class="sheet-title">{{ title }}</div>
            <div class="sheet-sub">
                <span>统计月份：{{ monthText }}</span>
                <span>制表日期：{{ madeDate }}</span>
            </div>
        </div>

        <!-- 分类收支 -->
        <div id="summary">
            <table>
                <thead>
                    <tr>
                        <th style="width: 26%">收支汇总</th>
                        <th style="width: 37%">收入分类统计</th>
                        <th style="width: 37%">支出分类统计</th>
                    </tr>
                </thead>
                <tbody>
                    <tr>
                        <td style="vertical-align: top">
                            <div class="summary-list">
                                <div class="summary-item">
                                    <span>总收入</span>
                                    <span class="fw-7 income">{{ formatAmount(summary.income) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>总支出</span>
                                    <span class="fw-7 expense">{{ formatAmount(summary.expense) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>年度结余</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.balance) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>结余率</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.balanceRate) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>月均收入</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.avgIncome) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>月均支出</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.avgExpense) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>月均结余</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.avgBalance) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>支出收入比</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ summary.expenseIncomeRatio }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>全年笔数</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ summary.count }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>笔均支出</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.avgPerExpense) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>有支出天数</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ summary.expenseDays }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>日均支出</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.dailyExpense) }}</span>
                                </div>
                            </div>
                        </td>
                        <td style="vertical-align: top">
                            <div class="cat-list">
                                <div v-if="incomeCategoryRows.length === 0" class="empty">本年暂无收入</div>
                                <div v-for="row in incomeCategoryRows" :key="'i-' + row.categoryId" class="cat-item">
                                    <span class="cat-name">{{ row.categoryName }}</span>
                                    <span class="income">{{ formatAmount(row.amount) }}</span>
                                </div>
                                <div v-if="incomeCategoryRows.length > 0" class="cat-total">
                                    <span>收入合计</span>
                                    <span class="fw-7 income">{{ formatAmount(summary.income) }}</span>
                                </div>
                            </div>
                        </td>
                        <td style="vertical-align: top">
                            <div class="cat-list">
                                <div v-if="expenseCategoryRows.length === 0" class="empty">本年暂无支出</div>
                                <div v-for="row in expenseCategoryRows" :key="'e-' + row.categoryId" class="cat-item">
                                    <span class="cat-name">{{ row.categoryName }}</span>
                                    <span class="expense">{{ formatAmount(row.amount) }}</span>
                                </div>
                                <div v-if="expenseCategoryRows.length > 0" class="cat-total">
                                    <span>支出合计</span>
                                    <span class="fw-7 expense">{{ formatAmount(summary.expense) }}</span>
                                </div>
                            </div>
                        </td>
                    </tr>
                </tbody>
            </table>
        </div>

        <!-- 月度收支趋势 -->
        <div class="detail">
            <div style="text-align: center; font-weight: bold; font-size: 13px; margin-bottom: 5px">月度收支趋势</div>
            <table>
                <thead>
                    <tr>
                        <th style="min-width: 65px">月份</th>
                        <th style="min-width: 65px">收入</th>
                        <th style="min-width: 65px">支出</th>
                        <th style="min-width: 65px">当月结余</th>
                        <th style="min-width: 65px">累计结余</th>
                        <th style="min-width: 65px">支出收入比</th>
                        <th style="min-width: 65px">较上月支出</th>
                        <th style="min-width: 65px">笔数</th>
                    </tr>
                </thead>
                <tbody>
                    <tr v-for="(row, idx) in monthlyTrendRows" :key="idx">
                        <td>{{ row.monthText }}</td>
                        <td class="num">{{ formatAmount(row.income) }}</td>
                        <td class="num">{{ formatAmount(row.expense) }}</td>
                        <td class="num" :class="row.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(row.balance) }}</td>
                        <td class="num" :class="row.cumulative >= 0 ? 'income' : 'expense'">{{ formatAmount(row.cumulative) }}</td>
                        <td class="num">{{ row.expenseIncomeRatio }}</td>
                        <td class="num">{{ row.compareLast }}</td>
                        <td class="num">{{ row.count }}</td>
                    </tr>
                    <tr v-if="monthlyTrendRows.length === 0">
                        <td colspan="8" class="empty">暂无趋势数据</td>
                    </tr>
                </tbody>
            </table>
        </div>

        <div class="stat-grid">
            <div class="stat-card">
                <div class="stat-title">年储蓄率</div>
                <div class="stat-value">35.2%</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">支出最高月</div>
                <div class="stat-value">2026年09月</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">支出最低月</div>
                <div class="stat-value">2026年02月</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">最大单笔支出</div>
                <div class="stat-value">8,600.00</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">日均支出</div>
                <div class="stat-value">172.14</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">Top5分类集中度</div>
                <div class="stat-value">78.6%</div>
            </div>
        </div>

        <div class="detail">
            <table>
                <thead>
                    <tr>
                        <th colspan="2" class="table-title">每月收支图表</th>
                    </tr>
                </thead>
                <tbody>
                    <tr>
                        <td colspan="2" style="padding: 8px 4px">
                            <svg class="month-chart" :viewBox="`0 0 ${chartW} ${chartH}`" preserveAspectRatio="xMidYMid meet">
                                <defs>
                                    <pattern id="hatch" width="4" height="4" patternUnits="userSpaceOnUse" patternTransform="rotate(45)">
                                        <line x1="0" y1="0" x2="0" y2="4" stroke="#000" stroke-width="1" />
                                    </pattern>
                                </defs>

                                <!-- 网格线 -->
                                <g>
                                    <line
                                        v-for="tick in chartTicks"
                                        :key="'g-' + tick.value"
                                        :x1="chartPad.left"
                                        :x2="chartW - chartPad.right"
                                        :y1="tick.y"
                                        :y2="tick.y"
                                        stroke="#bbb"
                                        stroke-width="0.8" />
                                    <text
                                        v-for="tick in chartTicks"
                                        :key="'gt-' + tick.value"
                                        :x="chartPad.left - 4"
                                        :y="tick.y + 3"
                                        text-anchor="end"
                                        font-size="9"
                                        fill="#333">
                                        {{ tick.label }}
                                    </text>
                                </g>

                                <!-- 每月两根柱：收入（白底黑边） / 支出（斜线黑边） -->
                                <g v-for="(m, i) in chartMonths" :key="'m-' + i">
                                    <rect :x="m.incomeX" :y="m.incomeY" :width="barW" :height="m.incomeH" fill="#fff" stroke="#000" stroke-width="1.2" />
                                    <rect
                                        :x="m.expenseX"
                                        :y="m.expenseY"
                                        :width="barW"
                                        :height="m.expenseH"
                                        fill="url(#hatch)"
                                        stroke="#000"
                                        stroke-width="1.2" />

                                    <!-- 异常值顶部标注 -->
                                    <text
                                        v-if="m.incomeOutlier"
                                        :x="m.incomeX + barW / 2"
                                        :y="m.incomeY - 2"
                                        text-anchor="middle"
                                        font-size="8"
                                        font-weight="700"
                                        fill="#000">
                                        {{ m.incomeLabel }}
                                    </text>
                                    <text
                                        v-if="m.expenseOutlier"
                                        :x="m.expenseX + barW / 2"
                                        :y="m.expenseY - 2"
                                        text-anchor="middle"
                                        font-size="8"
                                        font-weight="700"
                                        fill="#000">
                                        {{ m.expenseLabel }}
                                    </text>
                                </g>

                                <!-- 横轴 -->
                                <line
                                    :x1="chartPad.left"
                                    :x2="chartW - chartPad.right"
                                    :y1="chartH - chartPad.bottom"
                                    :y2="chartH - chartPad.bottom"
                                    stroke="#000"
                                    stroke-width="1" />

                                <!-- 月份标签 -->
                                <text
                                    v-for="(m, i) in chartMonths"
                                    :key="'x-' + i"
                                    :x="m.groupCenterX"
                                    :y="chartH - chartPad.bottom + 12"
                                    text-anchor="middle"
                                    font-size="9"
                                    fill="#000">
                                    {{ i + 1 }}月
                                </text>
                            </svg>

                            <!-- 图例：完全靠边框/纹理/线型区分，不依赖颜色 -->
                            <div class="chart-legend">
                                <span><i class="lg income"></i>收入（白柱）</span>
                                <span><i class="lg expense"></i>支出（斜线柱）</span>
                            </div>
                        </td>
                    </tr>
                </tbody>
            </table>
        </div>
        <div style="text-align: center; font-weight: bold; font-size: 13px; margin-bottom: 5px">年度分类深度分析</div>

        <div class="detail">
            <table class="cross-table">
                <thead>
                    <tr>
                        <th colspan="15" class="table-title">支出分类X月份交叉表</th>
                    </tr>
                    <tr>
                        <th style="min-width: 25px">分类</th>
                        <th style="min-width: 25px">1月</th>
                        <th style="min-width: 25px">2月</th>
                        <th style="min-width: 25px">3月</th>
                        <th style="min-width: 25px">4月</th>
                        <th style="min-width: 25px">5月</th>
                        <th style="min-width: 25px">6月</th>
                        <th style="min-width: 25px">7月</th>
                        <th style="min-width: 25px">8月</th>
                        <th style="min-width: 25px">9月</th>
                        <th style="min-width: 25px">10月</th>
                        <th style="min-width: 25px">11月</th>
                        <th style="min-width: 25px">12月</th>
                        <th style="min-width: 25px">合计</th>
                        <th style="min-width: 25px">占比</th>
                    </tr>
                </thead>
                <tbody>
                    <tr v-for="row in crossRows" :key="row.categoryId">
                        <td>{{ row.categoryName }}</td>
                        <td v-for="m in 12" :key="m" class="num">{{ formatAmount(row.months[m - 1]) }}</td>
                        <td class="num">{{ formatAmount(row.total) }}</td>
                        <td class="num">{{ row.ratio }}</td>
                    </tr>
                    <tr>
                        <td>合计</td>
                        <td v-for="m in 12" :key="m" class="num">{{ formatAmount(monthTotals[m - 1]) }}</td>
                        <td class="num">{{ formatAmount(grandTotal) }}</td>
                        <td class="num">100%</td>
                    </tr>
                </tbody>
            </table>
        </div>

        <div class="detail">
            <table>
                <thead>
                    <tr>
                        <th colspan="6" class="table-title">大额支出Top 20</th>
                    </tr>
                    <tr>
                        <th style="min-width: 65px">日期</th>
                        <th style="min-width: 90px">分类</th>
                        <th>备注</th>
                        <th style="min-width: 30px">收支</th>
                        <th>金额</th>
                        <th>全年占比</th>
                    </tr>
                </thead>
                <tbody>
                    <tr v-for="(row, idx) in topExpenseRows" :key="idx">
                        <td>{{ row.dateText }}</td>
                        <td>{{ row.categoryText }}</td>
                        <td class="remark-cell">{{ row.remark || "" }}</td>
                        <td>{{ row.direction }}</td>
                        <td class="num">{{ formatAmount(row.amount) }}</td>
                        <td class="num">{{ row.ratio }}</td>
                    </tr>
                    <tr v-if="topExpenseRows.length === 0">
                        <td colspan="6" class="empty">暂无数据</td>
                    </tr>
                </tbody>
            </table>
        </div>

        <div class="detail">
            <table>
                <thead>
                    <tr>
                        <th colspan="6" class="table-title">同比分析</th>
                    </tr>
                    <tr>
                        <th style="min-width: 65px">分类</th>
                        <th style="min-width: 65px">上年</th>
                        <th style="min-width: 65px">本年</th>
                        <th style="min-width: 65px">增减量</th>
                        <th style="min-width: 65px">增减率</th>
                        <th style="min-width: 65px">备注</th>
                    </tr>
                </thead>
                <tbody>
                    <tr v-for="(row, idx) in yoyRows" :key="idx">
                        <td>{{ row.categoryName }}</td>
                        <td class="num">{{ formatAmount(row.lastYear) }}</td>
                        <td class="num">{{ formatAmount(row.thisYear) }}</td>
                        <td class="num">{{ formatSignedAmount(row.diff) }}</td>
                        <td class="num">{{ row.rate }}</td>
                        <td class="remark-cell">{{ row.remark || "" }}</td>
                    </tr>
                    <tr v-if="yoyRows.length === 0">
                        <td colspan="6" class="empty">暂无同比数据</td>
                    </tr>
                </tbody>
            </table>
        </div>
        <!-- 备注 -->
        <div v-if="showRemark" class="remark-row">
            <span class="remark-label">备注：</span>
            <span class="remark-text">{{ remark }}</span>
        </div>
    </div>
</template>

<script>
import dayjs from "dayjs";
import { getCategoryPath } from "../../utils/category.js";
import { formatAmountValue } from "../../utils/utils.js";
import "./eprinter.css";

function normalizeRows(list) {
    return [...list].map((r) => ({ ...r, amount: Number(r.amount) || 0 })).sort((a, b) => b.amount - a.amount);
}

function sumRows(rows) {
    return rows.reduce((s, r) => s + r.amount, 0);
}

// 模拟数据（等年度接口就绪后替换）
const MOCK_INCOME = [
    { categoryId: "i1", categoryName: "工资", amount: 120000 },
    { categoryId: "i2", categoryName: "奖金", amount: 20000 },
    { categoryId: "i3", categoryName: "理财收益", amount: 8000 },
];

const MOCK_EXPENSE = [
    { categoryId: "e1", categoryName: "消费", amount: 41832 },
    { categoryId: "e2", categoryName: "其他", amount: 6228 },
    { categoryId: "e3", categoryName: "通讯", amount: 3132 },
    { categoryId: "e4", categoryName: "教育", amount: 2700 },
    { categoryId: "e5", categoryName: "餐饮", amount: 1975 },
    { categoryId: "e6", categoryName: "购物", amount: 1926 },
    { categoryId: "e7", categoryName: "旅行", amount: 1404 },
    { categoryId: "e8", categoryName: "育婴", amount: 1386 },
    { categoryId: "e9", categoryName: "交通", amount: 936 },
    { categoryId: "e10", categoryName: "小车", amount: 630 },
    { categoryId: "e11", categoryName: "摩托车", amount: 414 },
    { categoryId: "e12", categoryName: "交通", amount: 270 },
];

const MOCK_MONTHLY_TREND = [
    { monthText: "1月", income: 12000, expense: 5200, balance: 6800, cumulative: 6800, expenseIncomeRatio: "43.3%", compareLast: "--", count: 18 },
    { monthText: "2月", income: 11000, expense: 3200, balance: 7800, cumulative: 14600, expenseIncomeRatio: "29.1%", compareLast: "-38.5%", count: 12 },
    { monthText: "3月", income: 13000, expense: 5400, balance: 7600, cumulative: 22200, expenseIncomeRatio: "41.5%", compareLast: "+68.8%", count: 20 },
    { monthText: "4月", income: 12500, expense: 4800, balance: 7700, cumulative: 29900, expenseIncomeRatio: "38.4%", compareLast: "-11.1%", count: 17 },
    { monthText: "5月", income: 11500, expense: 6200, balance: 5300, cumulative: 35200, expenseIncomeRatio: "53.9%", compareLast: "+29.2%", count: 21 },
    { monthText: "6月", income: 14000, expense: 4100, balance: 9900, cumulative: 45100, expenseIncomeRatio: "29.3%", compareLast: "-33.9%", count: 15 },
    { monthText: "7月", income: 12800, expense: 6800, balance: 6000, cumulative: 51100, expenseIncomeRatio: "53.1%", compareLast: "+65.9%", count: 22 },
    { monthText: "8月", income: 12200, expense: 5900, balance: 6300, cumulative: 57400, expenseIncomeRatio: "48.4%", compareLast: "-13.2%", count: 19 },
    { monthText: "9月", income: 13500, expense: 8600, balance: 4900, cumulative: 62300, expenseIncomeRatio: "63.7%", compareLast: "+45.8%", count: 24 },
    { monthText: "10月", income: 12000, expense: 5700, balance: 6300, cumulative: 68600, expenseIncomeRatio: "47.5%", compareLast: "-33.7%", count: 16 },
    { monthText: "11月", income: 13000, expense: 6100, balance: 6900, cumulative: 75500, expenseIncomeRatio: "46.9%", compareLast: "+7.0%", count: 18 },
    { monthText: "12月", income: 15000, expense: 7100, balance: 7900, cumulative: 83400, expenseIncomeRatio: "47.3%", compareLast: "+16.4%", count: 20 },
];

const MOCK_CROSS = [
    { categoryId: "c1", categoryName: "消费", months: [3000, 2800, 3500, 3200, 3600, 2900, 3800, 3400, 4100, 3500, 3600, 3828], ratio: "10.5%" },
    { categoryId: "c2", categoryName: "餐饮", months: [1200, 1100, 1300, 1250, 1400, 1150, 1500, 1350, 1600, 1400, 1450, 1500], ratio: "14.9%" },
    { categoryId: "c3", categoryName: "交通", months: [800, 700, 900, 850, 950, 800, 1000, 900, 1100, 950, 980, 1020], ratio: "8.7%" },
];

const MOCK_TOP = [
    { dateText: "2026-09-18", categoryText: "消费", remark: "大额采购", direction: "支", amount: 8600, ratio: "13.8%" },
    { dateText: "2026-07-05", categoryText: "消费", remark: "家电", direction: "支", amount: 5200, ratio: "8.3%" },
    { dateText: "2026-03-22", categoryText: "旅行", remark: "机票酒店", direction: "支", amount: 3800, ratio: "6.1%" },
];

const MOCK_YOY = [
    { categoryName: "消费", lastYear: 36000, thisYear: 41832, diff: 5832, rate: "+16.2%", remark: "同比增加" },
    { categoryName: "餐饮", lastYear: 18000, thisYear: 19750, diff: 1750, rate: "+9.7%", remark: "" },
    { categoryName: "交通", lastYear: 9000, thisYear: 9360, diff: 360, rate: "+4.0%", remark: "" },
];

export default {
    name: "SheetYear",
    props: {
        title: { type: String, default: "年度报表" },
        loading: { type: Boolean, default: false },
        month: { type: String, default: "" },
        madeDate: { type: String, default: "" },
        remark: { type: String, default: "" },
        showRemark: { type: Boolean, default: true },
        showDetail: { type: Boolean, default: true },
        transactions: { type: Array, default: () => [] },
        categoryTree: { type: Array, default: () => [] },
        incomeList: { type: Array, default: () => MOCK_INCOME },
        expenseList: { type: Array, default: () => MOCK_EXPENSE },
    },
    computed: {
        monthText() {
            return this.month ? dayjs(this.month + "-01").format("YYYY年MM月") : "";
        },
        incomeCategoryRows() {
            return normalizeRows(this.incomeList.length ? this.incomeList : MOCK_INCOME);
        },
        expenseCategoryRows() {
            return normalizeRows(this.expenseList.length ? this.expenseList : MOCK_EXPENSE);
        },
        summary() {
            const incomeRows = this.incomeCategoryRows;
            const expenseRows = this.expenseCategoryRows;
            const income = sumRows(incomeRows);
            const expense = sumRows(expenseRows);
            const balance = income - expense;
            const months = 12;
            const count = this.monthlyTrendRows.reduce((s, r) => s + r.count, 0);
            const expenseDays = 210;
            const balanceRate = income ? ((balance / income) * 100).toFixed(1) + "%" : "0%";
            const expenseIncomeRatio = income ? ((expense / income) * 100).toFixed(1) + "%" : "0%";
            const avgIncome = income / months;
            const avgExpense = expense / months;
            const avgBalance = balance / months;
            const avgPerExpense = expenseRows.length ? expense / expenseRows.length : 0;
            const dailyExpense = expense / 365;

            return {
                income: Number(income.toFixed(2)),
                expense: Number(expense.toFixed(2)),
                balance: Number(balance.toFixed(2)),
                balanceRate,
                avgIncome: Number(avgIncome.toFixed(2)),
                avgExpense: Number(avgExpense.toFixed(2)),
                avgBalance: Number(avgBalance.toFixed(2)),
                expenseIncomeRatio,
                count,
                avgPerExpense: Number(avgPerExpense.toFixed(2)),
                expenseDays,
                dailyExpense: Number(dailyExpense.toFixed(2)),
            };
        },
        monthlyTrendRows() {
            return MOCK_MONTHLY_TREND;
        },
        crossRows() {
            return MOCK_CROSS;
        },
        monthTotals() {
            const totals = Array(12).fill(0);
            this.crossRows.forEach((row) => {
                (row.months || []).forEach((v, i) => {
                    totals[i] += Number(v) || 0;
                });
            });
            return totals;
        },
        grandTotal() {
            return this.monthTotals.reduce((s, v) => s + v, 0);
        },
        topExpenseRows() {
            return MOCK_TOP;
        },
        yoyRows() {
            return MOCK_YOY;
        },
        detailRows() {
            const tree = this.categoryTree;
            const rows = this.transactions.map((t) => {
                const amount = Number(t.amount) || 0;
                const path = getCategoryPath(tree, t.category_id) || t.category_title || "未知分类";
                return {
                    id: t.id,
                    dateText: dayjs(t.occ_time).format("YYYY-MM-DD"),
                    categoryText: path,
                    remark: t.remark,
                    direction: amount >= 0 ? "收" : "支",
                    signedAmount: Number(amount.toFixed(2)),
                    dateRowspan: 0,
                };
            });

            let i = 0;
            while (i < rows.length) {
                let j = i + 1;
                while (j < rows.length && rows[j].dateText === rows[i].dateText) j++;
                rows[i].dateRowspan = j - i;
                i = j;
            }
            return rows;
        },
        chartW() {
            return 760; // SVG 逻辑宽度
        },
        chartH() {
            return 220;
        },
        chartPad() {
            return { top: 24, right: 12, bottom: 28, left: 46 };
        },
        barW() {
            // 12 组，每组两根柱，组间留白
            const usable = this.chartW - this.chartPad.left - this.chartPad.right;
            const groupW = usable / 12;
            return Math.max(4, Math.floor(groupW * 0.28));
        },
        chartMax() {
            let max = 0;
            this.monthlyTrendRows.forEach((r) => {
                max = Math.max(max, Number(r.income) || 0, Number(r.expense) || 0);
            });
            // 向上取整到“好看”的刻度
            if (max <= 0) return 1000;
            const pow = Math.pow(10, Math.floor(Math.log10(max)));
            const ceil = Math.ceil(max / pow) * pow;
            return ceil;
        },
        chartTicks() {
            const steps = 4;
            const max = this.chartMax;
            const plotH = this.chartH - this.chartPad.top - this.chartPad.bottom;
            const ticks = [];
            for (let i = 0; i <= steps; i++) {
                const value = (max / steps) * i;
                const y = this.chartPad.top + plotH - (value / max) * plotH;
                ticks.push({
                    value,
                    y,
                    label: this.compactAmount(value),
                });
            }
            return ticks;
        },
        // 计算中位数，用于判断异常值
        medianValue() {
            const vals = [];
            this.monthlyTrendRows.forEach((r) => {
                vals.push(Number(r.income) || 0, Number(r.expense) || 0);
            });
            if (!vals.length) return 0;
            vals.sort((a, b) => a - b);
            const mid = Math.floor(vals.length / 2);
            return vals.length % 2 ? vals[mid] : (vals[mid - 1] + vals[mid]) / 2;
        },
        chartMonths() {
            const usable = this.chartW - this.chartPad.left - this.chartPad.right;
            const groupW = usable / 12;
            const plotH = this.chartH - this.chartPad.top - this.chartPad.bottom;
            const baseY = this.chartH - this.chartPad.bottom;
            const max = this.chartMax;
            const barW = this.barW;
            const median = this.medianValue;

            return this.monthlyTrendRows.map((r, i) => {
                const income = Number(r.income) || 0;
                const expense = Number(r.expense) || 0;
                const groupCenterX = this.chartPad.left + groupW * i + groupW / 2;
                const incomeX = groupCenterX - barW;
                const expenseX = groupCenterX;
                const incomeH = (income / max) * plotH;
                const expenseH = (expense / max) * plotH;
                const incomeY = baseY - incomeH;
                const expenseY = baseY - expenseH;

                // 异常值：大于中位数 5 倍
                const incomeOutlier = median > 0 && income > median * 5;
                const expenseOutlier = median > 0 && expense > median * 5;

                return {
                    groupCenterX,
                    incomeX,
                    expenseX,
                    incomeY,
                    expenseY,
                    incomeH,
                    expenseH,
                    incomeOutlier,
                    expenseOutlier,
                    incomeLabel: this.compactAmount(income),
                    expenseLabel: this.compactAmount(expense),
                };
            });
        },
        incomeLinePoints() {
            return this.chartMonths
                .map((m, i) => {
                    const income = Number(this.monthlyTrendRows[i].income) || 0;
                    const plotH = this.chartH - this.chartPad.top - this.chartPad.bottom;
                    const baseY = this.chartH - this.chartPad.bottom;
                    const y = baseY - (income / this.chartMax) * plotH;
                    return `${m.incomeX + this.barW / 2},${y}`;
                })
                .join(" ");
        },
        expenseLinePoints() {
            return this.chartMonths
                .map((m, i) => {
                    const expense = Number(this.monthlyTrendRows[i].expense) || 0;
                    const plotH = this.chartH - this.chartPad.top - this.chartPad.bottom;
                    const baseY = this.chartH - this.chartPad.bottom;
                    const y = baseY - (expense / this.chartMax) * plotH;
                    return `${m.expenseX + this.barW / 2},${y}`;
                })
                .join(" ");
        },
    },
    methods: {
        formatAmount(val) {
            return formatAmountValue(val);
        },
        formatSignedAmount(val) {
            const num = Number(val) || 0;
            return `${num >= 0 ? "+" : "-"}${formatAmountValue(Math.abs(num))}`;
        },
        compactAmount(val) {
            const num = Number(val) || 0;
            if (Math.abs(num) >= 10000) return (num / 10000).toFixed(1) + "万";
            return String(Math.round(num));
        },
    },
};
</script>

<style scoped>
.a4-sheet {
    width: 210mm;
    background: #fff;
    padding: 12mm;
    box-sizing: border-box;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
}

/* 6 个指标卡片 */
.stat-grid {
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 8px;
    margin-top: 10px;
}

.stat-card {
    border: 1px solid #000;
    padding: 8px 6px;
    text-align: center;
    box-sizing: border-box;
    min-height: 52px;
    display: flex;
    flex-direction: column;
    justify-content: center;
    gap: 4px;
}

.stat-title {
    font-size: 12px;
    color: #333;
    line-height: 1.2;
}

.stat-value {
    font-size: 15px;
    font-weight: 700;
    line-height: 1.2;
    font-variant-numeric: tabular-nums;
}

/* 柱状图 */
.month-chart {
    width: 100%;
    height: auto;
    display: block;
}

.chart-legend {
    display: flex;
    justify-content: center;
    flex-wrap: wrap;
    gap: 12px;
    margin-top: 4px;
    font-size: 11px;
    color: #000;
}

.chart-legend .lg {
    display: inline-block;
    width: 12px;
    height: 8px;
    margin-right: 4px;
    vertical-align: middle;
}

/* 收入：白底黑边 */
.chart-legend .lg.income {
    background: #fff;
    border: 1.2px solid #000;
}

/* 支出：黑白斜线纹理 */
.chart-legend .lg.expense {
    background: repeating-linear-gradient(-45deg, #000 0, #000 1px, #fff 1px, #fff 4px);
    border: 1.2px solid #000;
}

/* 收入趋势：实线 */
.chart-legend .lg.line-income {
    height: 0;
    border-top: 2px solid #000;
}

/* 支出趋势：虚线 */
.chart-legend .lg.line-expense {
    height: 0;
    border-top: 2px dashed #000;
}

/* 交叉表：15 列，固定布局 + 小字号避免溢出 */
.cross-table {
    table-layout: fixed;
    width: 100%;
    font-size: 9px;
    line-height: 1.2;
}

.cross-table th,
.cross-table td {
    padding: 2px 1px;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
}

/* 交叉表首列稍微宽一点，其余 14 列均分 */
.cross-table th:first-child,
.cross-table td:first-child {
    width: 52px;
    text-align: left;
}

/* 交叉表数值列右对齐 */
.cross-table .num {
    text-align: right;
    font-variant-numeric: tabular-nums;
}
</style>
