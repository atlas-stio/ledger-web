<!-- src/mobile/bill/index.vue -->
<script>
import dayjs from "dayjs";
import { List as VanList, BackTop as VanBackTop } from "vant";
import { GetTransactions, Getcategory, GetBillDetails } from "../../api/basic.js";
import { withDelay, convertToLimitOffset } from "../../utils/common.js";
import { getCategoryPath } from "../../utils/category.js";
import keepAliveScroll from "../../mixins/keepAliveScroll.js";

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

            // 分页参数
            page: 1,
            pageSize: 20,
            reqToken: 0,

            // 列表数据
            transactions: [],
            groupedTransactions: [],
        };
    },

    created() {
        // 内部缓存，非响应式
        this._idSet = new Set();
        this._tsCache = new Map();
        this._fetching = false;

        // 全局事件
        this.$globalBus.on("onRefresh", this.onRefresh);
        this.$globalBus.on("onDeleteTransaction", this.removeTransaction);
        this.$globalBus.on("onUpdateTransaction", this.updateTransaction);
        this.initPage();
    },

    beforeUnmount() {
        this.cleanupGlobalBus();
    },

    methods: {
        // 解绑全局事件
        cleanupGlobalBus() {
            const bus = this.$globalBus;
            if (!bus) return;
            const off = (evt, fn) => {
                if (typeof bus.off === "function") bus.off(evt, fn);
                else if (typeof bus.$off === "function") bus.$off(evt, fn);
            };
            off("onRefresh", this.onRefresh);
            off("onDeleteTransaction", this.removeTransaction);
            off("onUpdateTransaction", this.updateTransaction);
        },

        // 金额颜色
        amountClass(amount) {
            const n = Number(amount);
            if (Number.isNaN(n) || n === 0) return "";
            return n > 0 ? "text-red" : "text-black";
        },

        // 滚动容器（供 keepAliveScroll 使用）
        getScrollEl() {
            return this.$el || document.querySelector(".transaction-list-page");
        },

        // 初始化
        async initPage() {
            try {
                await this.ensureCategoryCache();
            } catch (e) {
                console.error("分类缓存加载失败", e);
            }
            await this.onLoad();
        },

        // 全量刷新：清空、回顶、重拉
        async onRefresh() {
            this.reqToken++;
            this.resetListState();
            this.resetScroll();
            try {
                await this.ensureCategoryCache(true);
            } catch (e) {
                console.error("分类缓存刷新失败", e);
            }
            await this.onLoad();
        },

        // 重置列表状态
        resetListState() {
            this.page = 1;
            this.finished = false;
            this.loading = false;
            this._fetching = false;
            this.transactions = [];
            this.groupedTransactions = [];
            this._idSet = new Set();
            this._tsCache = new Map();
        },

        // 加载下一页
        async onLoad() {
            if (this.finished) return;
            if (this._fetching) return;
            this._fetching = true;

            const token = ++this.reqToken;
            try {
                await this.loadNextPage(token);
            } catch (e) {
                console.error("加载失败", e);
                if (token === this.reqToken) this.finished = true;
            } finally {
                this.$nextTick(() => {
                    if (token !== this.reqToken) return;
                    this._fetching = false;
                    this.loading = false;
                    this.refreshing = false;
                });
            }
        },

        // 请求一页并合并
        async loadNextPage(token) {
            const snapPage = this.page;
            const params = convertToLimitOffset(snapPage, this.pageSize);
            const res = await withDelay(() => GetTransactions(params));

            if (token !== this.reqToken) return;

            const resp = res?.payload?.items || [];
            const categoryList = this.getCategoryCache();
            for (const item of resp) {
                item.category_title = getCategoryPath(categoryList, item.category_id) || "未知分类";
            }

            this.mergeIncremental(resp);

            if (resp.length < this.pageSize) this.finished = true;
            else this.page++;
        },

        // 增量合并（按时间顺序追加或重建）
        mergeIncremental(list) {
            if (!Array.isArray(list) || !list.length) return;

            const fresh = [];
            for (const item of list) {
                const sid = String(item.id);
                if (!this._idSet.has(sid)) {
                    this._idSet.add(sid);
                    fresh.push(item);
                }
            }
            if (!fresh.length) return;

            const last = this.transactions[this.transactions.length - 1];
            const firstNewTs = this.getTs(fresh[0]);
            const lastTs = last ? this.getTs(last) : Infinity;

            if (!last || firstNewTs <= lastTs) {
                for (const item of fresh) this.transactions.push(item);
            } else {
                this.transactions = this.transactions.concat(fresh);
                this.transactions.sort((a, b) => this.getTs(b) - this.getTs(a));
            }

            this.rebuildGroups();
        },

        // 根据 transactions 重建分组（整体替换，保证响应式）
        rebuildGroups() {
            const groupMap = new Map();
            for (const item of this.transactions) {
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
        },

        // 局部删除，保持位置
        removeTransaction(id) {
            const sid = String(id);
            if (!sid || sid === "undefined" || !this._idSet.has(sid)) return;

            this._idSet.delete(sid);
            this._tsCache.delete(sid);

            const idx = this.transactions.findIndex((it) => String(it.id) === sid);
            if (idx === -1) return;
            this.transactions.splice(idx, 1);

            this.rebuildGroups();

            this.$nextTick(() => {
                if (this.scrollEl) this.liveScrollTop = this.scrollEl.scrollTop;
            });
        },

        // 局部更新，保持位置
        async updateTransaction(id) {
            const sid = String(id);
            if (!sid || sid === "undefined" || !this._idSet.has(sid)) return;

            let data;
            try {
                const res = await GetBillDetails(sid);
                data = res?.payload;
            } catch (e) {
                console.error("获取最新账单失败", e);
                return;
            }
            if (!data) return;

            // 详情接口不返回 id，手动补回
            // TODO 建议后端返回
            data.id = id;

            // 详情返回 cid，列表用 category_id
            if (data.category_id === undefined && data.cid !== undefined) {
                data.category_id = data.cid;
            }

            // 补分类名
            const categoryList = this.getCategoryCache();
            const categoryId = data.category_id ?? data.cid;
            data.category_title = getCategoryPath(categoryList, categoryId) || "未知分类";

            // 替换 transactions 中的对应项
            const idx = this.transactions.findIndex((it) => String(it.id) === sid);
            if (idx === -1) return;
            this.transactions.splice(idx, 1, data);

            // 更新时间戳缓存
            this._tsCache.set(sid, this.parseTime(data.occ_time).getTime());

            // 重建分组
            this.rebuildGroups();

            // 同步滚动位置
            this.$nextTick(() => {
                if (this.scrollEl) this.liveScrollTop = this.scrollEl.scrollTop;
            });
        },

        // 取时间戳（带缓存）
        getTs(item) {
            const key = String(item.id);
            const cached = this._tsCache.get(key);
            if (cached !== undefined) return cached;
            const ts = this.parseTime(item.occ_time).getTime();
            this._tsCache.set(key, ts);
            return ts;
        },

        // 日期 key（YYYY-MM-DD）
        getDateKey(time) {
            return dayjs(this.parseTime(time)).format("YYYY-MM-DD");
        },

        // 统一转 Date
        parseTime(time) {
            if (time instanceof Date) return time;
            if (dayjs.isDayjs(time)) return time.toDate();
            return dayjs(time).toDate();
        },

        // 只显示时分
        formatTimeOnly(time) {
            return dayjs(this.parseTime(time)).format("HH:mm");
        },

        // 智能日期：MM月DD日 星期X（今天/昨天）
        formatSmartDate(time) {
            const target = dayjs(this.parseTime(time));
            const today = dayjs().startOf("day");
            const diffDays = target.startOf("day").diff(today, "day");
            const weekMap = ["星期日", "星期一", "星期二", "星期三", "星期四", "星期五", "星期六"];

            let text = `${target.format("MM月DD日")} ${weekMap[target.day()]}`;
            if (diffDays === 0) text += "（今天）";
            else if (diffDays === -1) text += "（昨天）";
            return text;
        },

        // 金额保留两位
        formatAmount(v) {
            return (Number(v) || 0).toFixed(2);
        },

        // 读分类缓存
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

        // 确保分类缓存存在
        async ensureCategoryCache(force = false) {
            if (!force && sessionStorage.getItem("category")) return;
            await this.loadAllCategory();
        },

        // 加载全部分类并缓存
        async loadAllCategory() {
            const [res1, res2] = await Promise.all([Getcategory({ direction: 2 }), Getcategory({ direction: 1 })]);
            const all = [...(res1?.payload?.items || []), ...(res2?.payload?.items || [])];
            sessionStorage.setItem("category", JSON.stringify(all));
        },

        // 跳转详情
        toDetail(id) {
            if (!id) return;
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
