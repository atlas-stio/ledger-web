<template>
    <div class="a4-sheet" v-loading="loading || innerLoading">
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
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ summary.balanceRate }}</span>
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
            <table>
                <thead>
                    <tr>
                        <th colspan="8" class="table-title">月度收支趋势</th>
                    </tr>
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
                <div class="stat-value">{{ cardSaveRate }}</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">支出最高月</div>
                <div class="stat-value">{{ cardMaxMonth }}</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">支出最低月</div>
                <div class="stat-value">{{ cardMinMonth }}</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">最大单笔支出</div>
                <div class="stat-value">{{ cardMaxSingle }}</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">日均支出</div>
                <div class="stat-value">{{ cardAvgDaily }}</div>
            </div>
            <div class="stat-card">
                <div class="stat-title">Top5分类集中度</div>
                <div class="stat-value">{{ cardTop5 }}</div>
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

                                <line
                                    :x1="chartPad.left"
                                    :x2="chartW - chartPad.right"
                                    :y1="chartH - chartPad.bottom"
                                    :y2="chartH - chartPad.bottom"
                                    stroke="#000"
                                    stroke-width="1" />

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
                        <th v-for="m in 12" :key="'h-' + m" style="min-width: 25px">{{ m }}月</th>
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

        <div v-if="showRemark" class="remark-row">
            <span class="remark-label">备注：</span>
            <span class="remark-text">{{ remark }}</span>
        </div>
    </div>
</template>

<script>
import dayjs from "dayjs";
import { GetStatistic, GetChartCategory, GetChartMonth, GetChartExpenseRank, GetTransactions } from "../../api/basic.js";
import { withDelay, convertToLimitOffset } from "../../utils/common.js";
import { getCategoryPath } from "../../utils/category.js";
import { formatAmountValue } from "../../utils/utils.js";
import "./eprinter.css";

function normalizeRows(list) {
    return [...list].map((r) => ({ ...r, amount: Number(r.amount) || 0 })).sort((a, b) => b.amount - a.amount);
}

function sumRows(rows) {
    return rows.reduce((s, r) => s + r.amount, 0);
}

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
    { categoryId: "c1", categoryName: "消费", months: [3000, 2800, 3500, 3200, 3600, 2900, 3800, 3400, 4100, 3500, 3600, 3828], total: 41832, ratio: "10.5%" },
    { categoryId: "c2", categoryName: "餐饮", months: [1200, 1100, 1300, 1250, 1400, 1150, 1500, 1350, 1600, 1400, 1450, 1500], total: 16250, ratio: "14.9%" },
    { categoryId: "c3", categoryName: "交通", months: [800, 700, 900, 850, 950, 800, 1000, 900, 1100, 950, 980, 1020], total: 10950, ratio: "8.7%" },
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

const PAGE_SIZE = 100;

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
        incomeList: { type: Array, default: () => [] },
        expenseList: { type: Array, default: () => [] },
    },
    data() {
        return {
            innerLoading: false,
            apiSummary: null,
            apiIncomeList: [],
            apiExpenseList: [],
            apiMonthlyTrend: [],
            apiExpenseRank: [],
            apiTransactions: [],
        };
    },
    computed: {
        year() {
            return this.month ? this.month.slice(0, 4) : dayjs().format("YYYY");
        },
        monthText() {
            return this.year ? `${this.year}年` : "";
        },
        incomeCategoryRows() {
            const list = this.apiIncomeList.length ? this.apiIncomeList : this.incomeList.length ? this.incomeList : MOCK_INCOME;
            return normalizeRows(list);
        },
        expenseCategoryRows() {
            const list = this.apiExpenseList.length ? this.apiExpenseList : this.expenseList.length ? this.expenseList : MOCK_EXPENSE;
            return normalizeRows(list);
        },
        allTransactions() {
            return this.apiTransactions.length ? this.apiTransactions : this.transactions;
        },
        summary() {
            const incomeRows = this.incomeCategoryRows;
            const expenseRows = this.expenseCategoryRows;
            const api = this.apiSummary || {};
            const income = Number(api.income) || sumRows(incomeRows);
            const expense = Number(api.expense) || sumRows(expenseRows);
            const balance = income - expense;
            const months = 12;
            const count = this.monthlyTrendRows.reduce((s, r) => s + (Number(r.count) || 0), 0) || this.allTransactions.length;
            const expenseTxs = this.allTransactions.filter((t) => Number(t.amount) < 0);
            const expenseDays = this.countExpenseDays();
            const balanceRate = income ? ((balance / income) * 100).toFixed(1) + "%" : "0%";
            const expenseIncomeRatio = income ? ((expense / income) * 100).toFixed(1) + "%" : "0%";
            const avgIncome = income / months;
            const avgExpense = expense / months;
            const avgBalance = balance / months;
            const avgPerExpense = expenseTxs.length ? expense / expenseTxs.length : 0;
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
            const list = this.apiMonthlyTrend;
            if (!list || !list.length) return MOCK_MONTHLY_TREND;

            let cumulative = 0;
            let prevExpense = null;
            return list.map((row, idx) => {
                const income = Number(row.income) || 0;
                const expense = Number(row.expense) || 0;
                const balance = income - expense;
                cumulative += balance;
                const ratio = income ? ((expense / income) * 100).toFixed(1) + "%" : "0%";
                let compareLast = "--";
                if (prevExpense != null && prevExpense !== 0) {
                    const diff = ((expense - prevExpense) / prevExpense) * 100;
                    compareLast = `${diff >= 0 ? "+" : ""}${diff.toFixed(1)}%`;
                }
                prevExpense = expense;
                return {
                    monthText: `${idx + 1}月`,
                    income,
                    expense,
                    balance,
                    cumulative,
                    expenseIncomeRatio: ratio,
                    compareLast,
                    count: 0,
                };
            });
        },
        crossRows() {
            const txs = this.allTransactions;
            if (!txs.length) return MOCK_CROSS;

            const map = new Map();
            let totalExpense = 0;
            txs.forEach((t) => {
                const amount = Number(t.amount) || 0;
                if (amount >= 0) return;
                const abs = Math.abs(amount);
                totalExpense += abs;
                const cid = t.category_id ?? "unknown";
                const cname = getCategoryPath(this.categoryTree, t.category_id) || t.category_title || "未知分类";
                if (!map.has(cid)) {
                    map.set(cid, { categoryId: cid, categoryName: cname, months: Array(12).fill(0) });
                }
                const m = dayjs(t.occ_time).month();
                const item = map.get(cid);
                item.months[m] += abs;
            });

            return [...map.values()]
                .map((row) => {
                    const total = row.months.reduce((s, v) => s + v, 0);
                    return {
                        ...row,
                        total,
                        ratio: totalExpense ? ((total / totalExpense) * 100).toFixed(1) + "%" : "0%",
                    };
                })
                .sort((a, b) => b.total - a.total);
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
            const txs = this.allTransactions;
            if (!txs.length) return MOCK_TOP;

            const totalExpense = txs.reduce((s, t) => {
                const a = Number(t.amount) || 0;
                return a < 0 ? s + Math.abs(a) : s;
            }, 0);

            return txs
                .filter((t) => Number(t.amount) < 0)
                .sort((a, b) => Number(a.amount) - Number(b.amount))
                .slice(0, 20)
                .map((t) => {
                    const abs = Math.abs(Number(t.amount) || 0);
                    return {
                        dateText: dayjs(t.occ_time).format("YYYY-MM-DD"),
                        categoryText: getCategoryPath(this.categoryTree, t.category_id) || t.category_title || "未知分类",
                        remark: t.remark,
                        direction: "支",
                        amount: abs,
                        ratio: totalExpense ? ((abs / totalExpense) * 100).toFixed(1) + "%" : "0%",
                    };
                });
        },
        yoyRows() {
            return MOCK_YOY;
        },
        // 指标卡
        cardSaveRate() {
            return this.summary.balanceRate;
        },
        cardMaxMonth() {
            const list = this.monthlyTrendRows;
            if (!list.length) return "--";
            const max = list.reduce((a, b) => (Number(b.expense) > Number(a.expense) ? b : a));
            return `${this.year}年${String(list.indexOf(max) + 1).padStart(2, "0")}月`;
        },
        cardMinMonth() {
            const list = this.monthlyTrendRows;
            if (!list.length) return "--";
            const min = list.reduce((a, b) => (Number(b.expense) < Number(a.expense) ? b : a));
            return `${this.year}年${String(list.indexOf(min) + 1).padStart(2, "0")}月`;
        },
        cardMaxSingle() {
            const top = this.topExpenseRows;
            if (!top.length) return "--";
            return formatAmountValue(top[0].amount);
        },
        cardAvgDaily() {
            return formatAmountValue(this.summary.dailyExpense);
        },
        cardTop5() {
            const expense = this.summary.expense;
            if (!expense) return "0%";
            const rank = this.apiExpenseRank.length
                ? this.apiExpenseRank.map((r) => Number(r.totalAmount ?? r.amount) || 0)
                : this.expenseCategoryRows.slice(0, 5).map((r) => r.amount);
            const top5 = rank.slice(0, 5).reduce((s, v) => s + v, 0);
            return ((top5 / expense) * 100).toFixed(1) + "%";
        },
        // 图表相关
        chartW() {
            return 760;
        },
        chartH() {
            return 220;
        },
        chartPad() {
            return { top: 24, right: 12, bottom: 28, left: 46 };
        },
        barW() {
            const usable = this.chartW - this.chartPad.left - this.chartPad.right;
            const groupW = usable / 12;
            return Math.max(4, Math.floor(groupW * 0.28));
        },
        chartMax() {
            let max = 0;
            this.monthlyTrendRows.forEach((r) => {
                max = Math.max(max, Number(r.income) || 0, Number(r.expense) || 0);
            });
            if (max <= 0) return 1000;
            const pow = Math.pow(10, Math.floor(Math.log10(max)));
            return Math.ceil(max / pow) * pow;
        },
        chartTicks() {
            const steps = 4;
            const max = this.chartMax;
            const plotH = this.chartH - this.chartPad.top - this.chartPad.bottom;
            const ticks = [];
            for (let i = 0; i <= steps; i++) {
                const value = (max / steps) * i;
                const y = this.chartPad.top + plotH - (value / max) * plotH;
                ticks.push({ value, y, label: this.compactAmount(value) });
            }
            return ticks;
        },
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
    },
    watch: {
        year: {
            immediate: true,
            handler() {
                this.loadYearAll();
            },
        },
    },
    methods: {
        countExpenseDays() {
            const txs = this.allTransactions;
            if (!txs.length) return 210;
            const set = new Set();
            txs.forEach((t) => {
                if (Number(t.amount) < 0) set.add(dayjs(t.occ_time).format("YYYY-MM-DD"));
            });
            return set.size;
        },
        async loadYearAll() {
            if (!this.year) return;
            this.innerLoading = true;
            try {
                const year = this.year;
                const [statRes, catRes, monthRes, rankRes] = await Promise.all([
                    GetStatistic({ sa: "s01", pt: "year", from: year }),
                    GetChartCategory({ ct: "year", td: year, lg: 1 }),
                    GetChartMonth({ ct: "year", td: year }),
                    GetChartExpenseRank({ ct: "year", td: year, dt: 2, tn: 5 }),
                ]);

                this.apiSummary = statRes?.payload || null;
                const catPayload = catRes?.payload || {};
                this.apiIncomeList = catPayload.incomeList || [];
                this.apiExpenseList = catPayload.expenseList || [];
                this.apiMonthlyTrend = monthRes?.payload || [];
                this.apiExpenseRank = rankRes?.payload?.list || [];

                await this.loadYearTransactions(year);
            } catch (err) {
                console.error("加载年度数据失败", err);
            } finally {
                this.innerLoading = false;
            }
        },
        async loadYearTransactions(year) {
            try {
                const from = dayjs(year + "-01-01")
                    .startOf("year")
                    .valueOf();
                const to = dayjs(year + "-01-01")
                    .endOf("year")
                    .valueOf();
                const allItems = [];
                let page = 1;
                let total = null;
                let fetched = 0;

                while (true) {
                    const params = {
                        ...convertToLimitOffset(page, PAGE_SIZE),
                        from,
                        to,
                        sort: "occ_at",
                        order: "asc",
                    };
                    const res = await withDelay(() => GetTransactions(params), 200);
                    const items = res.payload?.items || [];
                    const pageTotal = Number(res.payload?.page_info?.total);
                    if (Number.isFinite(pageTotal)) total = pageTotal;
                    allItems.push(...items);
                    fetched += items.length;
                    if (items.length === 0) break;
                    const hasMore = total != null ? fetched < total : items.length === PAGE_SIZE;
                    if (!hasMore) break;
                    page += 1;
                }

                allItems.forEach((item) => {
                    item.category_title = getCategoryPath(this.categoryTree, item.category_id) || "未知分类";
                });

                this.apiTransactions = allItems;
            } catch (e) {
                console.error("加载年度明细失败", e);
                this.apiTransactions = [];
            }
        },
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

.table-title {
    text-align: center !important;
    font-weight: 700;
    font-size: 13px;
}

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

.chart-legend .lg.income {
    background: #fff;
    border: 1.2px solid #000;
}

.chart-legend .lg.expense {
    background: repeating-linear-gradient(-45deg, #000 0, #000 1px, #fff 1px, #fff 4px);
    border: 1.2px solid #000;
}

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

.cross-table th:first-child,
.cross-table td:first-child {
    width: 52px;
    text-align: left;
}

.cross-table .num {
    text-align: right;
    font-variant-numeric: tabular-nums;
}
</style>
