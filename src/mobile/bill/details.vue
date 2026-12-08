<!-- src/mobile/bill/details.vue -->
<template>
    <div class="details-container">
        <van-nav-bar title="账单详情" left-arrow @click-left="$router.replace({ name: 'MobileBill' })" right-text="刷新" @click-right="refreshData" />
        <div class="card-box">
            <div class="title text-black">{{ categoryName || "\u00A0" }}</div>
            <div class="price" :class="amountClass(amountText)">{{ amountText || "\u00A0" }}</div>
            <div class="label">时间：{{ formatTime(detailData.occ_time) || "\u00A0" }}</div>
            <div class="label">备注：{{ detailData.remark || "\u00A0" }}</div>

            <div class="detail" v-if="detailData.detail && detailData.detail.length > 0">
                <div>明细：</div>
                <div class="detail-item" v-for="(item, index) in displayDetailRows" :key="index">
                    <span class="d-name">{{ item.name || "\u00A0" }}</span>
                    <span class="d-align-box">
                        <span class="part">{{ item.quantity }}{{ item.unit }}</span>
                        <span class="sign">×</span>
                        <span class="part">{{ item.price }}元</span>
                        <span class="sign">=</span>
                        <span class="part total">{{ item.total }}元</span>
                    </span>
                </div>
            </div>

            <div class="divider" />

            <div class="btn-group">
                <button class="btn delete-btn" @click="handleDelete">删除</button>
                <button class="btn edit-btn" :disabled="editing" @click="openEdit">
                    <van-loading v-if="editing" size="16" color="#fff" />
                    <span v-else>编辑</span>
                </button>
            </div>
        </div>

        <!-- 编辑容器 -->
        <EditTrans ref="editTrans" @success="onRefresh" />

        <!-- 引入dialog会引入样式，否则showConfirmDialog会丢失样式 -->
        <van-dialog />
    </div>
</template>

<script>
import dayjs from "dayjs";
import { showConfirmDialog, showToast } from "vant";
import { GetBillDetails, DelTransactions, Getcategory } from "../../api/basic.js";
import { getCategoryPath } from "../../utils/category.js";
import EditTrans from "../comp/EditTrans.vue";

// 明细占位行：与真实行结构一致，保证首次渲染高度与数据到达后一致
const EMPTY_DETAIL_ROW = {
    name: "",
    quantity: "",
    unit: "",
    price: "",
    total: "",
};

export default {
    name: "MobileBillDetails",
    components: { EditTrans },
    data() {
        return {
            billId: "",
            detailData: {
                cid: "",
                amount: "",
                occ_time: "",
                remark: "",
                detail: [],
            },
            // 初始不用"加载中..."，避免文字长度变化导致布局跳动
            categoryName: "",

            editing: false,
        };
    },
    computed: {
        // 金额展示：正数加 +，负数原样，空返回空
        amountText() {
            const raw = this.detailData.amount;
            if (raw === "" || raw === null || raw === undefined) return "";
            const num = Number(raw);
            if (isNaN(num)) return String(raw);
            if (num > 0) return `+${raw}`;
            return String(raw);
        },
        // 明细展示：有数据用数据，无数据时返回 1 条空白占位行（结构、高度完全一致）
        displayDetailRows() {
            const rows = this.detailData.detail;
            if (Array.isArray(rows) && rows.length > 0) return rows;
            return [EMPTY_DETAIL_ROW];
        },
    },
    mounted() {
        this.billId = this.$route.params.id;
        this.getBillDetail();
    },
    methods: {
        formatTime(time) {
            if (!time) return "";
            return dayjs(time).format("YYYY-MM-DD HH:mm:ss");
        },
        amountClass(amount) {
            const n = Number(amount);
            if (Number.isNaN(n) || n === 0) return "";
            return n > 0 ? "text-red" : "text-1";
        },

        async getCategoryList() {
            let categoryList = [];
            try {
                categoryList = JSON.parse(localStorage.getItem("category")) || [];
            } catch (e) {
                console.log(e);
            }

            if (categoryList && categoryList.length > 0) {
                return categoryList;
            }

            try {
                const [res1, res2] = await Promise.all([Getcategory({ direction: 2 }), Getcategory({ direction: 1 })]);
                categoryList = [...(res1.payload?.items || []), ...(res2.payload?.items || [])];
                localStorage.setItem("category", JSON.stringify(categoryList));
            } catch (e) {
                console.error("加载分类失败", e);
            }
            return categoryList;
        },

        async getBillDetail() {
            try {
                const res = await GetBillDetails(this.billId);
                this.detailData = res.payload || {};
                const categoryList = await this.getCategoryList();
                const name = getCategoryPath(categoryList, this.detailData.cid);
                this.categoryName = name || "未分类";
            } catch (err) {
                console.error("获取详情失败：", err);
                this.categoryName = "获取失败";
            }
        },

        async refreshData() {
            try {
                localStorage.removeItem("category");
                showToast("刷新中...");
                await this.getBillDetail();
            } catch {
                showToast("刷新失败");
            }
        },

        async handleDelete() {
            try {
                await showConfirmDialog({
                    title: "确认删除",
                    message: "确定要删除这条账单记录吗？删除后无法恢复",
                    confirmButtonText: "删除",
                    cancelButtonText: "取消",
                    confirmButtonColor: "#ee0a24",
                });
                await DelTransactions(this.billId);
                this.$router.back();
            } catch (err) {
                if (err === "cancel") {
                    return;
                }
                console.error("删除失败：", err);
            }
        },

        async openEdit() {
            if (!this.billId || this.editing) return;
            this.editing = true;
            try {
                await this.$refs.editTrans.onOpenDialog(this.billId);
            } catch (e) {
                console.error("打开编辑失败", e);
            } finally {
                this.editing = false;
            }
        },

        async onRefresh() {
            await this.getBillDetail();
        },
    },
};
</script>

<style lang="less" scoped>
.details-container {
    height: 100vh;
    display: flex;
    flex-direction: column;
    background-color: var(--color-background);
}
.card-box {
    background: #fff;
    border-radius: 8px;
    margin: 12px;
    padding: 20px;
}
.title {
    text-align: center;
    font-size: 16px;
    margin-top: 50px;
    margin-bottom: 12px;
    min-height: 22px; /* 固定高度，占位不塌陷 */
}
.price {
    text-align: center;
    font-size: 24px;
    font-weight: bold;
    margin-top: 20px;
    margin-bottom: 20px;
    min-height: 32px; /* 固定高度 */
}
.label {
    font-size: 14px;
    color: #666;
    text-align: left;
    margin-bottom: 8px;
    min-height: 20px;
}

/* 明细布局 */
.detail {
    font-size: 14px;
    color: #666;

    .detail-item {
        display: flex;
        justify-content: space-between;
        align-items: center;
        margin-top: 8px;
        color: #333;
        min-height: 20px; /* 每条明细固定高度，占位行同样生效 */
    }

    .d-name {
        font-weight: 500;
        flex-shrink: 0;
        margin-right: 12px;
        min-width: 40px; /* 占位时宽度不塌 */
    }

    .d-align-box {
        display: flex;
        align-items: center;
        gap: 6px;
        flex-shrink: 0;
    }

    .part {
        display: inline-block;
        text-align: right;
    }

    .sign {
        width: 12px;
        text-align: center;
    }

    .total {
        width: 50px;
        font-weight: 500;
    }
}

.divider {
    height: 1px;
    background-color: #f0f0f0;
    margin: 10px 0 20px;
}
.btn-group {
    display: flex;
    gap: 12px;
    margin-top: 10px;
}
.btn {
    flex: 1;
    height: 44px;
    border-radius: 6px;
    font-size: 14px;
    border: none;
    cursor: pointer;
    display: flex;
    align-items: center;
    justify-content: center;
}
.delete-btn {
    background-color: #f5f5f5;
    color: #666;
}
.edit-btn {
    background-color: #409eff;
    color: #fff;
}
.edit-btn:disabled {
    opacity: 0.6;
    cursor: not-allowed;
}
</style>
