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
                <button class="btn delete-btn" :disabled="deleting || editing" @click="handleDelete">
                    <van-loading v-if="deleting" size="16" color="#666" />
                    <span v-else>删除</span>
                </button>
                <button class="btn edit-btn" :disabled="editing || deleting" @click="openEdit">
                    <van-loading v-if="editing" size="16" color="#fff" />
                    <span v-else>编辑</span>
                </button>
            </div>
        </div>

        <EditTrans ref="editTrans" @success="onEditSuccess" />

        <van-dialog />
    </div>
</template>

<script>
import dayjs from "dayjs";
import { showConfirmDialog, showToast } from "vant";
import { GetBillDetails, DelTransactions, Getcategory } from "../../api/basic.js";
import { getCategoryPath } from "../../utils/category.js";
import EditTrans from "../comp/EditTrans.vue";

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
            categoryName: "",
            editing: false,
            deleting: false, // 删除中，用于按钮 loading
            deleteFlag: 1, // 1=可删除, 0=删除中，防重复点击
        };
    },
    computed: {
        amountText() {
            const raw = this.detailData.amount;
            if (raw === "" || raw === null || raw === undefined) return "";
            const num = Number(raw);
            if (isNaN(num)) return String(raw);
            if (num > 0) return `+${raw}`;
            return String(raw);
        },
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
            if (this.deleteFlag === 0) return;
            this.deleteFlag = 0;
            this.deleting = true;

            try {
                await showConfirmDialog({
                    title: "确认删除",
                    message: "确定要删除这条账单记录吗？删除后无法恢复",
                    confirmButtonText: "删除",
                    cancelButtonText: "取消",
                    confirmButtonColor: "#ee0a24",
                });
                const deletedId = this.billId;
                await DelTransactions(this.billId);

                // 通知列表局部移除，位置不变
                this.$globalBus.emit("onDeleteTransaction", deletedId);
                this.$router.back();
            } catch (err) {
                this.deleteFlag = 1;
                if (err === "cancel") return;
                console.error("删除失败：", err);
            } finally {
                this.deleting = false;
            }
        },

        async openEdit() {
            if (!this.billId || this.editing || this.deleting) return;
            this.editing = true;
            try {
                await this.$refs.editTrans.onOpenDialog(this.billId);
            } catch (e) {
                console.error("打开编辑失败", e);
            } finally {
                this.editing = false;
            }
        },

        // 编辑成功：刷新详情页 + 通知列表局部更新
        async onEditSuccess() {
            await this.getBillDetail();
            this.$globalBus.emit("onUpdateTransaction", this.billId);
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
    min-height: 22px;
}
.price {
    text-align: center;
    font-size: 24px;
    font-weight: bold;
    margin-top: 20px;
    margin-bottom: 20px;
    min-height: 32px;
}
.label {
    font-size: 14px;
    color: #666;
    text-align: left;
    margin-bottom: 8px;
    min-height: 20px;
}
.detail {
    font-size: 14px;
    color: #666;
    .detail-item {
        display: flex;
        justify-content: space-between;
        align-items: center;
        margin-top: 8px;
        color: #333;
        min-height: 20px;
    }
    .d-name {
        font-weight: 500;
        flex-shrink: 0;
        margin-right: 12px;
        min-width: 40px;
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
.edit-btn:disabled,
.delete-btn:disabled {
    opacity: 0.6;
    cursor: not-allowed;
}
</style>
