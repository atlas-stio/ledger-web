<template>
    <div class="archive-page">
        <div class="content-wrapper">
            <!-- 左侧 A4 预览 -->
            <div class="preview-area">
                <SheetMonth
                    v-if="mode === 'month'"
                    title="月度账目归档"
                    :loading="loading"
                    :month="month"
                    :made-date="madeDate"
                    :remark="remark"
                    :show-remark="showRemark"
                    :show-detail="showDetail"
                    :transactions="transactions"
                    :category-tree="categoryTree"
                    :income-list="incomeList"
                    :expense-list="expenseList" />

                <SheetYear
                    v-else
                    :loading="loading"
                    title="年度报表"
                    :month="year + '-01'"
                    :made-date="madeDate"
                    :remark="remark"
                    :show-remark="showRemark"
                    :show-detail="showDetail"
                    :transactions="transactions"
                    :category-tree="categoryTree"
                    :income-list="incomeList"
                    :expense-list="expenseList" />
            </div>

            <!-- 右侧操作区 -->
            <div class="side-panel">
                <div class="panel-title">
                    归档打印
                    <div class="mode-switch">
                        <el-button size="small" :type="mode === 'month' ? 'primary' : 'default'" @click="switchMode('month')"> 月度 </el-button>
                        <el-button size="small" :type="mode === 'year' ? 'primary' : 'default'" @click="switchMode('year')"> 年度 </el-button>
                    </div>
                </div>

                <!-- 月度：统计月份 -->
                <div v-if="mode === 'month'" class="panel-block">
                    <div class="block-label">统计月份</div>
                    <el-date-picker
                        v-model="month"
                        type="month"
                        format="YYYY年MM月"
                        value-format="YYYY-MM"
                        :clearable="false"
                        :editable="false"
                        style="width: 100%"
                        @change="onMonthChange" />
                    <div class="month-nav">
                        <el-button size="small" @click="changeMonth(-1)">上个月</el-button>
                        <el-button size="small" @click="goCurrentMonth">本月</el-button>
                        <el-button size="small" @click="changeMonth(1)">下个月</el-button>
                    </div>
                </div>

                <!-- 年度：统计年份 -->
                <div v-else class="panel-block">
                    <div class="block-label">统计年份</div>
                    <el-date-picker
                        v-model="year"
                        type="year"
                        format="YYYY年"
                        value-format="YYYY"
                        :clearable="false"
                        :editable="false"
                        style="width: 100%"
                        @change="onYearChange" />
                    <div class="month-nav">
                        <el-button size="small" @click="changeYear(-1)">上一年</el-button>
                        <el-button size="small" @click="goCurrentYear">本年</el-button>
                        <el-button size="small" @click="changeYear(1)">下一年</el-button>
                    </div>
                </div>

                <!-- 月度：备注 -->
                <div v-if="mode === 'month'" class="panel-block">
                    <div class="block-label">备注</div>
                    <el-input v-model="remark" type="textarea" :rows="3" placeholder="备注" />
                </div>

                <!-- 制表日期 -->
                <div class="panel-block">
                    <div class="block-label">制表日期</div>
                    <el-date-picker v-model="madeDate" type="date" format="YYYY-MM-DD" value-format="YYYY-MM-DD" :clearable="false" style="width: 100%" />
                </div>

                <!-- 月度：备注 / 明细 -->
                <div v-if="mode === 'month'" class="panel-block">
                    <el-checkbox v-model="showRemark">备注</el-checkbox>
                    <el-checkbox v-model="showDetail">明细</el-checkbox>
                </div>

                <div class="btn-row">
                    <el-button type="primary" :icon="Refresh" :loading="loading" @click="loadData">刷新数据</el-button>
                    <el-button type="success" :icon="Printer" :disabled="loading" @click="onPrint">打印</el-button>
                </div>
            </div>
        </div>
    </div>
</template>

<script>
import { Refresh, Printer } from "@element-plus/icons-vue";
import dayjs from "dayjs";
import { GetTransactions, Getcategory, GetChartCategory } from "../../api/basic.js";
import { msg } from "../../utils/message.ts";
import { withDelay, convertToLimitOffset } from "../../utils/common.js";
import { getCategoryPath } from "../../utils/category.js";
import { SessStor } from "../../utils/utils.js";
import { SK_LEDGER_ALL_CATEGORY } from "../../utils/constants.js";
import { setRouteQuery, getRouteQuery } from "../../utils/routeQuery";
import { ePrinter } from "./printer.js";
import ePrintCss from "./eprinter.css?raw";
import SheetMonth from "./SheetMonth.vue";
import SheetYear from "./SheetYear.vue";

const PAGE_SIZE = 100;
const QUERY_KEYS = ["month", "made", "mode", "year"];
const QUERY_DEFAULTS = { month: "", made: "", mode: "", year: "" };

export default {
    name: "ArchivePrint",
    components: { SheetMonth, SheetYear },
    setup() {
        return { Refresh, Printer };
    },
    data() {
        return {
            loading: false,
            mode: "month", // "month" | "year"
            month: dayjs().format("YYYY-MM"),
            year: dayjs().format("YYYY"),
            madeDate: dayjs().format("YYYY-MM-DD"),
            remark: "",
            showRemark: true,
            showDetail: true,
            transactions: [],
            categoryTree: [],
            incomeList: [],
            expenseList: [],
            isReady: false,
        };
    },
    computed: {
        // Query params to keep in sync with the URL
        urlQuery() {
            return {
                month: this.month || "",
                made: this.madeDate || "",
                mode: this.mode || "month",
                year: this.year || "",
            };
        },
    },
    watch: {
        // Sync current filters to the URL whenever they change
        urlQuery() {
            this.syncToUrl();
        },
    },
    created() {
        // Restore filters from the URL query
        const saved = getRouteQuery(this.$route, QUERY_KEYS, QUERY_DEFAULTS);

        const month = this.parseDatePart(saved.month, "month");
        if (month) this.month = month;

        const made = this.parseDatePart(saved.made, "day");
        if (made) this.madeDate = made;

        if (saved.mode === "year" || saved.mode === "month") {
            this.mode = saved.mode;
        }

        const year = this.parseDatePart(saved.year, "year");
        if (year) this.year = year;

        // Mark ready after mount so the first syncToUrl is skipped
        this.$nextTick(() => {
            this.isReady = true;
        });

        this.loadAll();
    },
    methods: {
        switchMode(val) {
            if (this.mode === val) return;
            this.mode = val;
            // 目前年度复用月度数据，所以不需要重新请求；等年度接口好了再在这里按 mode 加载
            // this.loadAll();
        },

        /**
         * Parse a URL date parameter.
         * @param {string} val
         * @param {"year"|"month"|"day"} precision
         * @returns {string|null} normalized "YYYY" / "YYYY-MM" / "YYYY-MM-DD", or null if invalid
         */
        parseDatePart(val, precision) {
            if (!val) return null;
            const re = precision === "year" ? /^([0-9]{4})$/ : precision === "month" ? /^([0-9]{4})-([0-9]{1,2})$/ : /^([0-9]{4})-([0-9]{1,2})-([0-9]{1,2})$/;
            const m = re.exec(String(val).trim());
            if (!m) return null;

            const year = Number(m[1]);
            const month = precision === "year" ? 1 : Number(m[2]);
            const day = precision === "day" ? Number(m[3]) : 1;
            if (year < 1900 || year > 3000 || month < 1 || month > 12) return null;
            if (day < 1 || day > 31) return null;

            const pad = (n) => String(n).padStart(2, "0");
            if (precision === "year") return `${year}`;
            return precision === "month" ? `${year}-${pad(month)}` : `${year}-${pad(month)}-${pad(day)}`;
        },

        syncToUrl() {
            if (!this.isReady) return;
            setRouteQuery(this.$router, this.$route, this.urlQuery);
        },

        onMonthChange() {
            this.loadAll();
        },

        changeMonth(offset) {
            const base = this.month ? dayjs(this.month + "-01") : dayjs();
            this.month = base.add(offset, "month").format("YYYY-MM");
            this.loadAll();
        },

        goCurrentMonth() {
            this.month = dayjs().format("YYYY-MM");
            this.loadAll();
        },

        onYearChange() {
            this.loadAll();
        },

        changeYear(offset) {
            const base = this.year ? dayjs(this.year + "-01-01") : dayjs();
            this.year = base.add(offset, "year").format("YYYY");
            this.loadAll();
        },

        goCurrentYear() {
            this.year = dayjs().format("YYYY");
            this.loadAll();
        },

        loadData() {
            this.loadAll();
        },

        async loadAll() {
            await this.loadCategory();
            await Promise.all([this.loadTransactions(), this.loadCategoryChart()]);
        },

        async loadCategory() {
            try {
                const storage = SessStor(SK_LEDGER_ALL_CATEGORY, []);
                const cached = storage.get();
                if (Array.isArray(cached) && cached.length > 0) {
                    this.categoryTree = cached;
                    return;
                }
                const results = await Promise.allSettled([Getcategory({ direction: 1 }), Getcategory({ direction: 2 })]);
                const list = [];
                results.forEach((r) => {
                    if (r.status === "fulfilled") {
                        const items = r.value.payload?.items;
                        if (Array.isArray(items)) list.push(...items);
                    }
                });
                storage.set(list);
                this.categoryTree = list;
            } catch (e) {
                console.error("加载分类失败", e);
            }
        },

        buildMonthRange() {
            const start = dayjs(this.month + "-01").startOf("month");
            return { from: start.valueOf(), to: start.endOf("month").valueOf() };
        },

        buildMonthRangeForChart() {
            const start = dayjs(this.month + "-01").startOf("month");
            return {
                from: start.format("YYYY-MM-DD"),
                to: start.endOf("month").format("YYYY-MM-DD"),
            };
        },

        // Paginate through all transactions in the selected month.
        // Assignment happens only on success, so the previous month's rows
        // stay visible until the new data is fully fetched.
        async loadTransactions() {
            this.loading = true;
            try {
                const { from, to } = this.buildMonthRange();
                const allItems = [];
                let page = 1;
                let total = null; // total count from API, if provided
                let fetched = 0; // items fetched so far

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

                // Resolve category paths against the loaded tree
                allItems.forEach((item) => {
                    item.category_title = getCategoryPath(this.categoryTree, item.category_id) || "未知分类";
                });

                this.transactions = allItems;
            } catch (err) {
                msg.error("加载数据失败：" + err);
            } finally {
                this.loading = false;
            }
        },

        async loadCategoryChart() {
            try {
                const { from, to } = this.buildMonthRangeForChart();
                const res = await withDelay(() => GetChartCategory({ from, to, lg: 1 }));
                const payload = res.payload || {};
                this.incomeList = payload.incomeList || [];
                this.expenseList = payload.expenseList || [];
            } catch (err) {
                console.error("加载大类汇总失败：", err);
                this.incomeList = [];
                this.expenseList = [];
            }
        },

        onPrint() {
            const dom = this.$el.querySelector(".a4-sheet");
            ePrinter(dom, ePrintCss);
        },
    },
};
</script>

<style scoped>
@import url(./eprinter.css);

.archive-page {
    padding: 20px;
    box-sizing: border-box;
}

.archive-page .content-wrapper {
    display: flex;
    justify-content: center;
    align-items: flex-start;
    gap: 24px;
}

.archive-page .preview-area {
    flex: 0 0 auto;
}

.archive-page .side-panel {
    width: 260px;
    flex-shrink: 0;
    background: #fff;
    border-radius: 2px;
    padding: 16px;
    height: fit-content;
    position: sticky;
    top: 0;
    align-self: flex-start;
    box-shadow: 0 2px 8px rgba(0, 0, 0, 0.06);
    box-sizing: border-box;
}

.archive-page .side-panel .panel-title {
    display: flex;
    justify-content: space-between;
    align-items: center;
    font-size: 16px;
    font-weight: 600;
    margin-bottom: 16px;
    color: #303133;
}

.archive-page .side-panel .panel-title .mode-switch {
    display: flex;
    gap: 6px;
}

.archive-page .side-panel .panel-title .mode-switch .el-button {
    margin-left: 0;
}

.archive-page .side-panel .panel-block {
    margin-bottom: 16px;
}

.archive-page .side-panel .panel-block .block-label {
    font-size: 13px;
    color: #606266;
    margin-bottom: 6px;
}

.archive-page .side-panel .panel-block .month-nav {
    display: flex;
    gap: 6px;
    margin-top: 8px;
}

.archive-page .side-panel .panel-block .month-nav .el-button,
.archive-page .side-panel .btn-row .el-button {
    flex: 1;
    margin-left: 0;
}

.archive-page .side-panel .btn-row {
    display: flex;
    gap: 8px;
}
</style>
