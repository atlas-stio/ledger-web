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
                        <th style="width: 26%">汇总</th>
                        <th style="width: 37%">收入汇总</th>
                        <th style="width: 37%">支出汇总</th>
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
                                    <span>结余</span>
                                    <span class="fw-7" :class="summary.balance >= 0 ? 'income' : 'expense'">{{ formatAmount(summary.balance) }}</span>
                                </div>
                                <div class="summary-item">
                                    <span>笔数</span>
                                    <span class="fw-7">{{ summary.count }}</span>
                                </div>
                            </div>
                        </td>
                        <td style="vertical-align: top">
                            <div class="cat-list">
                                <div v-if="incomeCategoryRows.length === 0" class="empty">本月暂无收入</div>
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
                                <div v-if="expenseCategoryRows.length === 0" class="empty">本月暂无支出</div>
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

        <!-- 备注 -->
        <div v-if="showRemark" class="remark-row">
            <span class="remark-label">备注：</span>
            <span class="remark-text">{{ remark }}</span>
        </div>

        <!-- 明细 -->
        <div v-if="showDetail" class="detail">
            <table>
                <thead>
                    <tr>
                        <th style="min-width: 65px">日期</th>
                        <th style="min-width: 90px">分类</th>
                        <th>备注</th>
                        <th style="min-width: 30px">收支</th>
                        <th>金额</th>
                    </tr>
                </thead>
                <tbody>
                    <tr v-for="(row, idx) in detailRows" :key="row.id || idx">
                        <td v-if="row.dateRowspan > 0" :rowspan="row.dateRowspan">{{ row.dateText }}</td>
                        <td>{{ row.categoryText }}</td>
                        <td class="remark-cell">{{ row.remark || "" }}</td>
                        <td>{{ row.direction === "收" ? "+" : "−" }}</td>
                        <td class="num">{{ formatSignedAmount(row.signedAmount) }}</td>
                    </tr>
                    <tr v-if="detailRows.length === 0">
                        <td colspan="5" class="empty">本月暂无明细</td>
                    </tr>
                </tbody>
            </table>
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

export default {
    name: "MonthSheet",
    props: {
        title: { type: String, default: "账目归档" },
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
    computed: {
        monthText() {
            return this.month ? dayjs(this.month + "-01").format("YYYY年MM月") : "";
        },
        incomeCategoryRows() {
            return normalizeRows(this.incomeList);
        },
        expenseCategoryRows() {
            return normalizeRows(this.expenseList);
        },
        summary() {
            const incomeRows = this.incomeCategoryRows;
            const expenseRows = this.expenseCategoryRows;
            const hasChart = incomeRows.length > 0 || expenseRows.length > 0;

            let income = 0;
            let expense = 0;

            if (hasChart) {
                income = sumRows(incomeRows);
                expense = sumRows(expenseRows);
            } else {
                this.transactions.forEach((t) => {
                    const amount = Number(t.amount) || 0;
                    if (amount >= 0) income += amount;
                    else expense += Math.abs(amount);
                });
            }

            return {
                income: Number(income.toFixed(2)),
                expense: Number(expense.toFixed(2)),
                balance: Number((income - expense).toFixed(2)),
                count: this.transactions.length,
            };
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
    },
    methods: {
        formatAmount(val) {
            return formatAmountValue(val);
        },
        formatSignedAmount(val) {
            const num = Number(val) || 0;
            return `${num >= 0 ? "+" : "-"}${formatAmountValue(Math.abs(num))}`;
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
</style>
