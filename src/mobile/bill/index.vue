<!-- src/mobile/bill/index.vue -->
<script>
import dayjs from "dayjs";
import { GetTransactions, Getcategory } from "../../api/basic.js";
import { withDelay, convertToLimitOffset } from "../../utils/common.js";
import { getCategoryPath } from "../../utils/category.js";
import keepAliveScroll from "../../mixins/keepAliveScroll.js";

import { List as VanList, BackTop as VanBackTop } from "vant";

export default {
    name: "AccountListMob",
    components: { VanList, VanBackTop },
    mixins: [keepAliveScroll],
    data() {
        return {
            dateMode: "normal",
            loading: false,
            finished: false,
            refreshing: false,

            // 分页（偏移量 + 页大小）
            page: 1,
            pageSize: 20,
            reqToken: 0,

            // 数据
            transactions: [],
            groupedTransactions: [],
        };
    },

    created() {
        // 非响应式内部缓存，放实例属性避免 Vue 深度劫持
        this._idSet = new Set();
        this._groupIndex = new Map();
        this._tsCache = new Map();
        this._fetching = false;

        this.$globalBus.on("onRefresh", this.onRefresh);
        this.initPage();
    },

    beforeUnmount() {
        this.cleanupGlobalBus();
    },

    methods: {
        cleanupGlobalBus() {
            const bus = this.$globalBus;
            if (!bus) return;
            if (typeof bus.off === "function") bus.off("onRefresh", this.onRefresh);
            else if (typeof bus.$off === "function") bus.$off("onRefresh", this.onRefresh);
        },

        amountClass(amount) {
            const n = Number(amount);
            if (Number.isNaN(n) || n === 0) return "";
            return n > 0 ? "text-red" : "text-black";
        },

        /* ============================================================
         *  覆盖 mixin：滚动容器是组件根节点 .transaction-list-page
         * ============================================================ */
        getScrollEl() {
            return this.$el || document.querySelector(".transaction-list-page");
        },

        /* ============================================================
         *  一、初始化 / 刷新
         * ============================================================ */
        async initPage() {
            try {
                await this.ensureCategoryCache();
            } catch (e) {
                console.error("分类缓存加载失败", e);
            }
            await this.onLoad();
        },

        async onRefresh() {
            this.reqToken++;
            this.resetListState();
            this.resetScroll(); // 数据变了，回到顶部
            try {
                await this.ensureCategoryCache(true);
            } catch (e) {
                console.error("分类缓存刷新失败", e);
            }
            await this.onLoad();
        },

        resetListState() {
            this.page = 1;
            this.finished = false;
            this.loading = false;
            this._fetching = false;
            this.transactions = [];
            this.groupedTransactions = [];
            this._idSet = new Set();
            this._groupIndex = new Map();
            this._tsCache = new Map();
        },

        /* ============================================================
         *  二、滑动加载（van-list @load）
         * ============================================================ */
        async onLoad() {
            if (this.finished) return;
            if (this._fetching) return;
            this._fetching = true;

            const token = ++this.reqToken;
            try {
                await this.loadNextPage(token);
            } catch (e) {
                console.error("加载失败", e);
                // 失败时停止自动加载，避免 van-list 死循环重试打爆接口
                if (token === this.reqToken) {
                    this.finished = true;
                }
            } finally {
                this.$nextTick(() => {
                    // 过期请求不要动锁，否则会误放新请求的 _fetching
                    if (token !== this.reqToken) return;
                    this._fetching = false;
                    this.loading = false;
                    this.refreshing = false;
                });
            }
        },

        async loadNextPage(token) {
            const snapPage = this.page;
            const params = convertToLimitOffset(snapPage, this.pageSize);
            const res = await withDelay(() => GetTransactions(params));

            if (token !== this.reqToken) return;

            const resp = res?.payload?.items || [];

            // 补分类名
            const categoryList = this.getCategoryCache();
            for (const item of resp) {
                item.category_title = getCategoryPath(categoryList, item.category_id) || "未知分类";
            }

            this.mergeIncremental(resp);

            if (resp.length < this.pageSize) {
                this.finished = true;
            } else {
                this.page++;
            }
        },

        /* ============================================================
         *  三、增量合并（正常路径 O(k)，异常回退 O(n log n)）
         * ============================================================ */
        mergeIncremental(list) {
            if (!Array.isArray(list) || !list.length) return;

            // 1. 去重（String(id)），构建 fresh
            const fresh = [];
            for (const item of list) {
                const sid = String(item.id);
                if (!this._idSet.has(sid)) {
                    this._idSet.add(sid);
                    fresh.push(item);
                }
            }
            if (!fresh.length) return;

            // 2. 判断能否纯追加：新数据首条 <= 现有末条（正常分页）
            const last = this.transactions[this.transactions.length - 1];
            const firstNewTs = this.getTs(fresh[0]);
            const lastTs = last ? this.getTs(last) : Infinity;

            if (!last || firstNewTs <= lastTs) {
                this.appendTransactions(fresh); // 正常路径：O(k)
            } else {
                this.rebuildAll(this.transactions.concat(fresh)); // 乱序回退：O(n log n)
            }
        },

        appendTransactions(fresh) {
            for (const item of fresh) this.transactions.push(item);
            this.appendToGroups(fresh);
        },

        /** 增量分组：只触碰受影响的组，不重建其它组 */
        appendToGroups(fresh) {
            const groups = this.groupedTransactions;
            const touched = new Set();

            for (const item of fresh) {
                const key = this.getDateKey(item.occ_time);
                let group = this._groupIndex.get(key);
                if (!group) {
                    // 正常路径下新组一定在末尾（fresh desc 且首条 <= 末条）
                    group = {
                        key,
                        dateText: this.formatSmartDate(item.occ_time),
                        items: [],
                        income: 0,
                        expense: 0,
                    };
                    this._groupIndex.set(key, group);
                    groups.push(group);
                }
                group.items.push(item);
                const amt = Number(item.amount) || 0;
                if (amt > 0) group.income += amt;
                else if (amt < 0) group.expense += Math.abs(amt);
                touched.add(group);
            }

            // 仅对触碰到的组做组内稳定排序（通常 1~2 组，代价可忽略）
            for (const g of touched) {
                if (g.items.length > 1) {
                    g.items.sort((a, b) => this.getTs(b) - this.getTs(a));
                }
            }
        },

        /** 异常路径：全量排序 + 全量重建 */
        rebuildAll(allList) {
            allList.sort((a, b) => this.getTs(b) - this.getTs(a));
            this.transactions = allList;

            const groupMap = new Map();
            for (const item of allList) {
                const key = this.getDateKey(item.occ_time);
                if (!groupMap.has(key)) {
                    groupMap.set(key, {
                        key,
                        dateText: this.formatSmartDate(item.occ_time),
                        items: [],
                        income: 0,
                        expense: 0,
                    });
                }
                const g = groupMap.get(key);
                g.items.push(item);
                const amt = Number(item.amount) || 0;
                if (amt > 0) g.income += amt;
                else if (amt < 0) g.expense += Math.abs(amt);
            }

            const groups = Array.from(groupMap.values());
            for (const g of groups) {
                g.items.sort((a, b) => this.getTs(b) - this.getTs(a));
            }
            groups.sort((a, b) => this.getTs(b.items[0]) - this.getTs(a.items[0]));

            this.groupedTransactions = groups;
            this._groupIndex = new Map(groups.map((g) => [g.key, g]));
        },

        /* ============================================================
         *  四、时间 / 分组 key（带缓存）
         * ============================================================ */
        getTs(item) {
            const key = String(item.id);
            const cached = this._tsCache.get(key);
            if (cached !== undefined) return cached;
            const ts = this.parseTime(item.occ_time).getTime();
            this._tsCache.set(key, ts);
            return ts;
        },

        getDateKey(time) {
            return dayjs(this.parseTime(time)).format("YYYY-MM-DD");
        },

        parseTime(time) {
            if (time instanceof Date) return time;
            if (dayjs.isDayjs(time)) return time.toDate();
            return dayjs(time).toDate();
        },

        /* ============================================================
         *  五、格式化
         * ============================================================ */
        formatTimeOnly(time) {
            return dayjs(this.parseTime(time)).format("HH:mm");
        },

        formatSmartDate(time) {
            const target = dayjs(this.parseTime(time));
            const today = dayjs().startOf("day");
            const diffDays = target.startOf("day").diff(today, "day");
            const weekMap = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"];

            // normal 默认：MM月DD日 星期X（今天/昨天），不带年份
            let text = `${target.format("MM月DD日")} ${weekMap[target.day()]}`;
            if (diffDays === 0) text += "（今天）";
            else if (diffDays === -1) text += "（昨天）";
            return text;
        },

        formatAmount(v) {
            return (Number(v) || 0).toFixed(2);
        },

        /* ============================================================
         *  六、分类缓存
         * ============================================================ */
        getCategoryCache() {
            const raw = sessionStorage.getItem("category");
            if (!raw) return [];
            try {
                const arr = JSON.parse(raw);
                return Array.isArray(arr) ? arr : [];
            } catch {
                return [];
            }
        },

        async ensureCategoryCache(force = false) {
            if (!force && sessionStorage.getItem("category")) return;
            await this.loadAllCategory();
        },

        async loadAllCategory() {
            const [res1, res2] = await Promise.all([Getcategory({ direction: 2 }), Getcategory({ direction: 1 })]);
            const all = [...(res1?.payload?.items || []), ...(res2?.payload?.items || [])];
            sessionStorage.setItem("category", JSON.stringify(all));
        },

        /* ============================================================
         *  七、交互
         * ============================================================ */
        toDetail(id) {
            // 离开时 mixin 的 deactivated 会自动保存滚动位置
            this.$router.push({ path: `/bill/${id}` });
        },
    },
};
</script>

<template>
    <div class="transaction-list-page">
        <van-list v-model:loading="loading" :finished="finished" finished-text="没有更多了" @load="onLoad" :offset="100">
            <div v-for="group in groupedTransactions" :key="group.key" class="card-box">
                <div class="date-title">
                    <span style="color: #303030">{{ group.dateText }}</span>
                    <div class="amount-row">
                        <span v-if="group.income > 0">收 {{ formatAmount(group.income) }}</span>
                        <span v-if="group.expense > 0">支 {{ formatAmount(group.expense) }}</span>
                    </div>
                </div>
                <div class="title-line" />

                <div class="card-content">
                    <div class="item" v-for="item in group.items" :key="item.id" @click="toDetail(item.id)">
                        <!-- 左侧：分类 + 时间备注（靠上） -->
                        <div class="item-left">
                            <div class="item-category text-black">
                                {{ item.category_title || "未知分类" }}
                            </div>
                            <div class="item-sub-info">
                                <div class="item-time">
                                    {{ formatTimeOnly(item.occ_time) }}
                                </div>
                                <div class="item-remark">{{ item.remark }}</div>
                            </div>
                        </div>
                        <div class="item-amount" :class="amountClass(item.amount)">
                            {{ formatAmount(item.amount) }}
                        </div>
                    </div>
                </div>
            </div>
        </van-list>
        <van-back-top bottom="60" :offset="1000" />
    </div>
</template>

<style scoped lang="less">
.transaction-list-page {
    width: 100%;
}

.card-box {
    background: #fff;
    border-radius: 8px;
    margin: 12px;
}

.date-title {
    font-size: 14px;
    color: #333;
    padding: 16px 16px;
    display: flex;
    justify-content: space-between;
    align-items: center;
    gap: 12px;
}

.amount-row {
    display: flex;
    gap: 10px;
    font-size: 12px;
    color: #999;
}

.title-line {
    height: 1px;
    background: #eee;
    margin-bottom: 5px;
}

.card-content {
    padding: 0 16px;
}

.item {
    padding: 10px 0;
    position: relative;
    font-size: 14px;
    cursor: pointer;
    display: flex;
    justify-content: space-between;
    align-items: flex-start;
    gap: 12px;
}

.item + .item::before {
    content: "";
    position: absolute;
    box-sizing: border-box;
    top: 0;
    left: 0;
    right: 0;
    height: 1px;
    background: #ebedf0;
    transform: scaleY(0.5);
    pointer-events: none;
}

.item-left {
    flex: 1;
    min-width: 0;
    display: flex;
    flex-direction: column;
}

.item-category {
    font-size: 15px;
}

.item-sub-info {
    display: flex;
    margin-top: 4px;
}

.item-time {
    font-size: 12px;
    color: #999;
    margin-right: 10px;
}
.item-remark {
    font-size: 12px;
    color: #999;
}

.item-amount {
    font-size: 15px;
    font-weight: 600;
    flex-shrink: 0;
    align-self: center;
}
</style>
