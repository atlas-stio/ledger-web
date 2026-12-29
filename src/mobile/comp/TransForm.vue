<template>
    <van-popup :show="show" @update:show="onUpdateShow" closeable round position="bottom" :style="{ height: '85%' }">
        <div class="add-body">
            <!-- 顶部：收支 + 时间 -->
            <div class="top-row">
                <div class="btn-group">
                    <van-button round size="mini" class="dir-btn" :type="formdata.direction === 2 ? 'primary' : 'default'" @click="switchDirection(2)">
                        {{ T.expense }}
                    </van-button>
                    <van-button round size="mini" class="dir-btn" :type="formdata.direction === 1 ? 'primary' : 'default'" @click="switchDirection(1)">
                        {{ T.income }}
                    </van-button>
                </div>
                <div class="btn-group">
                    <van-button round type="default" size="mini" class="time-btn" @click="showDatePicker = true">
                        {{ dateText }}
                    </van-button>
                    <van-button round type="default" size="mini" class="time-btn" @click="showTimePicker = true">
                        {{ currentTime }}
                    </van-button>
                </div>
            </div>

            <!-- 金额 + 明细入口 -->
            <div class="amount-row">
                <input
                    id="amount-input"
                    name="amount"
                    type="text"
                    :aria-label="T.amountAriaLabel"
                    class="amount-input"
                    :placeholder="T.amountPlaceholder"
                    v-model="formdata.amount" />
                <van-button type="default" class="detail-btn" @click="showDetailPopup = true">
                    {{ T.addDetail }}{{ detailRows.length ? `(${detailRows.length})` : "" }}
                </van-button>
            </div>

            <!-- 分类 -->
            <div v-loading="loading" class="category-wrap">
                <template v-for="(row, rowIdx) in categoryRows" :key="rowIdx">
                    <div class="category-row">
                        <div
                            v-for="item in row"
                            :key="item.id"
                            class="cate-item"
                            :class="{ active: activeParentId === item.id }"
                            @click="selectParent(item, rowIdx)">
                            {{ item.name }}
                        </div>
                    </div>

                    <div v-if="activeRowIndex === rowIdx && activeSubList.length" class="category-row">
                        <div
                            v-for="sub in activeSubList"
                            :key="sub.id"
                            class="cate-item sub"
                            :class="{ active: activeSubId === sub.id }"
                            @click="selectSub(sub)">
                            {{ sub.name }}
                        </div>
                    </div>
                </template>
            </div>

            <!-- 备注 -->
            <van-field v-model="formdata.remark" name="remark" class="remark-field" :placeholder="T.remarkPlaceholder" />

            <!-- 操作按钮 -->
            <div class="action-row">
                <van-button type="default" block :disabled="submitting" @click="onCancel">{{ T.cancel }}</van-button>
                <van-button type="primary" block :loading="submitting" :loading-text="T.submitting" @click="onSubmit">{{ T.submit }}</van-button>
            </div>
        </div>

        <!-- 日期选择 -->
        <van-calendar v-model:show="showDatePicker" :min-date="new Date(2020, 0, 1)" :row-height="40" @confirm="onConfirmDate" />

        <!-- 时间选择 -->
        <van-popup v-model:show="showTimePicker" round position="bottom">
            <van-time-picker
                v-model="tempTime"
                :title="T.timePickerTitle"
                :columns-type="['hour', 'minute', 'second']"
                @confirm="onConfirmTime"
                @cancel="showTimePicker = false" />
        </van-popup>

        <!-- 明细编辑弹窗 -->
        <van-popup v-model:show="showDetailPopup" closeable round position="bottom" :style="{ height: '80%' }">
            <div class="detail-popup">
                <div class="detail-popup-title">{{ T.detailTitle }}</div>

                <div class="detail-toolbar">
                    <van-button type="primary" size="small" class="small-btn" @click="addDetailRow">{{ T.addRow }}</van-button>
                    <div class="detail-toolbar-total">{{ T.totalLabel }}{{ totalAmount.toFixed(4) }}</div>
                </div>

                <div v-if="!detailRows.length" class="detail-empty">{{ T.detailEmpty }}</div>

                <div class="detail-list">
                    <div v-for="(row, index) in detailRows" :key="row.id" class="detail-card">
                        <div class="detail-card-head">
                            <span class="detail-card-index">#{{ index + 1 }}</span>
                            <van-button size="mini" type="danger" plain class="mini-btn" @click="removeDetailRow(index)">{{ T.remove }}</van-button>
                        </div>
                        <van-field v-model="row.name" class="detail-field" name="detail-name" :label="T.nameLabel" :placeholder="T.namePlaceholder" />
                        <div class="detail-card-row">
                            <van-field
                                v-model="row.quantity"
                                class="detail-field"
                                name="detail-quantity"
                                :label="T.quantityLabel"
                                :placeholder="T.quantityPlaceholder"
                                type="number"
                                @input="calculateTotal(index)" />
                            <van-field v-model="row.unit" class="detail-field" name="detail-unit" :label="T.unitLabel" :placeholder="T.unitPlaceholder" />
                        </div>
                        <div class="detail-card-row">
                            <van-field
                                v-model="row.price"
                                class="detail-field"
                                name="detail-price"
                                :label="T.priceLabel"
                                :placeholder="T.pricePlaceholder"
                                type="number"
                                @input="calculateTotal(index)" />
                            <van-field
                                v-model="row.total"
                                class="detail-field"
                                name="detail-total"
                                :label="T.totalFieldLabel"
                                :placeholder="T.totalFieldPlaceholder"
                                readonly />
                        </div>
                    </div>
                </div>

                <div class="detail-popup-footer">
                    <van-button type="primary" block @click="showDetailPopup = false">{{ T.done }}</van-button>
                </div>
            </div>
        </van-popup>
    </van-popup>
</template>

<script>
import { msg } from "../../utils/message.ts";
import dayjs from "dayjs";

// 展示组件默认文案：容器未传的项全部使用这里的默认汉字
const DEFAULT_TEXTS = {
    // 顶部
    expense: "支出",
    income: "收入",
    today: "今天",
    // 金额
    amountAriaLabel: "金额",
    amountPlaceholder: "请输入金额",
    addDetail: "添加明细",
    // 备注
    remarkPlaceholder: "写点备注...",
    // 底部按钮
    cancel: "取消",
    submit: "保存",
    submitting: "提交中...",
    // 时间选择器
    timePickerTitle: "选择时间",
    // 明细弹窗
    detailTitle: "编辑明细",
    addRow: "添加一行",
    totalLabel: "总计：",
    detailEmpty: '暂无明细，点击"添加一行"开始录入',
    nameLabel: "名称",
    namePlaceholder: "物品名称",
    quantityLabel: "数量",
    quantityPlaceholder: "数量",
    unitLabel: "单位",
    unitPlaceholder: "单位",
    priceLabel: "单价",
    pricePlaceholder: "单价",
    totalFieldLabel: "总额",
    totalFieldPlaceholder: "总额",
    remove: "删除",
    done: "完成",
    // 校验提示
    errTime: "请选择时间",
    errAmountEmpty: "请输入金额",
    errAmountInvalid: "请输入正确的金额",
    errCategory: "请选择分类",
    errDetailName: (i) => `第${i}行明细：请输入物品名称`,
    errDetailQuantity: (i) => `第${i}行明细：请输入有效的数量`,
    errDetailUnit: (i) => `第${i}行明细：请输入有效的单位`,
    errDetailPrice: (i) => `第${i}行明细：请输入有效的单价`,
};

export default {
    name: "TransForm",
    props: {
        show: { type: Boolean, default: false },
        mode: { type: String, default: "add" }, // 'add' | 'edit'
        loading: { type: Boolean, default: false },
        submitting: { type: Boolean, default: false },
        categoryList: { type: Array, default: () => [] },
        initialData: { type: Object, default: null },
        // 容器可覆盖任意文案项，未覆盖的走 DEFAULT_TEXTS
        texts: { type: Object, default: () => ({}) },
    },
    emits: ["update:show", "direction-change", "submit"],
    data() {
        return {
            formdata: {
                direction: 2,
                amount: "",
                cid: "",
                occ_time: "",
                remark: "",
            },
            detailRows: [],
            tags: [],

            currentTime: dayjs().format("HH:mm:ss"),
            tempTime: ["00", "00", "00"],
            selectDate: dayjs().format("YYYY-MM-DD"),

            showDatePicker: false,
            showTimePicker: false,
            showDetailPopup: false,

            activeRowIndex: -1,
            activeParentId: null,
            activeSubList: [],
            activeSubId: null,
        };
    },
    computed: {
        // 合并后的文案：容器传入优先，否则用默认汉字
        T() {
            return { ...DEFAULT_TEXTS, ...(this.texts || {}) };
        },
        categoryRows() {
            const rows = [];
            const list = this.categoryList || [];
            for (let i = 0; i < list.length; i += 5) rows.push(list.slice(i, i + 5));
            return rows;
        },
        dateText() {
            return this.selectDate === dayjs().format("YYYY-MM-DD") ? this.T.today : this.selectDate;
        },
        totalAmount() {
            return this.detailRows.reduce((sum, row) => sum + (Number(row.total) || 0), 0);
        },
    },
    watch: {
        show(val) {
            if (val) this.initForm();
        },
        initialData: {
            deep: true,
            handler() {
                if (this.show) this.initForm();
            },
        },
        categoryList() {
            if (this.show) this.applyCategoryById(this.formdata.cid);
        },
    },
    methods: {
        // ---------- 弹窗控制 ----------
        onUpdateShow(val) {
            this.$emit("update:show", val);
        },
        onCancel() {
            this.$emit("update:show", false);
        },

        // ---------- 回填 ----------
        initForm() {
            const data = this.initialData || {};
            const direction = data.direction ?? 2;
            const occ = data.occ_time ? dayjs(data.occ_time) : dayjs();

            this.formdata = {
                direction,
                amount: data.amount === "" || data.amount == null ? "" : String(data.amount),
                cid: data.cid ?? "",
                occ_time: data.occ_time || occ.format("YYYY-MM-DDTHH:mm:ssZZ"),
                remark: data.remark ?? "",
            };
            this.selectDate = occ.format("YYYY-MM-DD");
            this.currentTime = occ.format("HH:mm:ss");
            this.tempTime = [occ.format("HH"), occ.format("mm"), occ.format("ss")];

            this.detailRows = (data.detail || []).map((row) => ({
                id: Date.now() + Math.random(),
                name: row.name ?? "",
                quantity: row.quantity != null ? String(row.quantity) : "",
                price: row.price != null ? String(row.price) : "",
                total: row.total != null ? String(row.total) : "",
                unit: row.unit ?? "",
            }));
            this.tags = Array.isArray(data.tags) ? [...data.tags] : [];

            this.resetCategory();
            this.applyCategoryById(this.formdata.cid);
        },
        resetCategory() {
            this.activeRowIndex = -1;
            this.activeParentId = null;
            this.activeSubList = [];
            this.activeSubId = null;
        },
        applyCategoryById(categoryId) {
            if (categoryId == null || categoryId === "") return;
            const rows = this.categoryRows;
            for (let r = 0; r < rows.length; r++) {
                const row = rows[r];
                for (let c = 0; c < row.length; c++) {
                    const parent = row[c];
                    if (parent.id === categoryId) {
                        this.activeParentId = parent.id;
                        this.activeRowIndex = r;
                        this.activeSubList = parent.children || [];
                        this.activeSubId = null;
                        return;
                    }
                    const children = parent.children || [];
                    const sub = children.find((s) => s.id === categoryId);
                    if (sub) {
                        this.activeParentId = parent.id;
                        this.activeRowIndex = r;
                        this.activeSubList = children;
                        this.activeSubId = sub.id;
                        return;
                    }
                }
            }
        },

        // ---------- 时间 ----------
        syncOccTime() {
            this.formdata.occ_time = `${this.selectDate}T${this.currentTime}+0800`;
        },
        onConfirmDate(date) {
            this.selectDate = dayjs(date).format("YYYY-MM-DD");
            this.syncOccTime();
            this.showDatePicker = false;
        },
        onConfirmTime({ selectedValues }) {
            this.currentTime = selectedValues.join(":");
            this.syncOccTime();
            this.showTimePicker = false;
        },

        // ---------- 方向 / 分类 ----------
        switchDirection(val) {
            if (this.formdata.direction === val) return;
            this.formdata.direction = val;
            this.formdata.cid = "";
            this.resetCategory();
            this.$emit("direction-change", val);
        },
        selectParent(parent, rowIdx) {
            this.activeParentId = parent.id;
            this.activeRowIndex = rowIdx;
            this.activeSubList = parent.children || [];
            this.activeSubId = null;
            this.formdata.cid = parent.id;
        },
        selectSub(sub) {
            this.activeSubId = sub.id;
            this.formdata.cid = sub.id;
        },

        // ---------- 明细 ----------
        addDetailRow() {
            this.detailRows.push({
                id: Date.now() + Math.random(),
                name: "",
                quantity: "",
                price: "",
                total: "",
                unit: "",
            });
        },
        removeDetailRow(index) {
            this.detailRows.splice(index, 1);
        },
        calculateTotal(index) {
            const row = this.detailRows[index];
            if (row && row.quantity !== "" && row.price !== "") {
                row.total = (Number(row.quantity) * Number(row.price)).toFixed(4);
            } else {
                row.total = "";
            }
        },

        // ---------- 校验 / 提交 ----------
        validate() {
            const T = this.T;
            if (!this.formdata.occ_time) return T.errTime;
            if (this.formdata.amount === "" || this.formdata.amount === null) return T.errAmountEmpty;

            const amountNum = Number(this.formdata.amount);
            if (isNaN(amountNum) || amountNum <= 0) return T.errAmountInvalid;
            if (!this.formdata.cid) return T.errCategory;

            for (let i = 0; i < this.detailRows.length; i++) {
                const row = this.detailRows[i];
                if (!row.name) return T.errDetailName(i + 1);
                if (row.quantity === "" || isNaN(Number(row.quantity)) || Number(row.quantity) <= 0) return T.errDetailQuantity(i + 1);
                if (!row.unit) return T.errDetailUnit(i + 1);
                if (row.price === "" || isNaN(Number(row.price)) || Number(row.price) <= 0) return T.errDetailPrice(i + 1);
            }
            return "";
        },
        buildPayload() {
            return {
                direction: this.formdata.direction,
                amount: Number(this.formdata.amount), // 正数，符号交给容器
                cid: this.formdata.cid,
                occ_time: this.formdata.occ_time,
                remark: this.formdata.remark,
                detail: this.detailRows.map((row) => ({
                    name: row.name,
                    quantity: Number(row.quantity),
                    price: Number(row.price),
                    total: Number(row.total),
                    unit: row.unit,
                })),
                tags: this.tags,
            };
        },
        onSubmit() {
            if (this.submitting) return;
            const err = this.validate();
            if (err) return msg.error(err);
            this.$emit("submit", this.buildPayload());
        },
    },
};
</script>

<style scoped>
/* ========== 主体 ========== */
.add-body {
    margin: 40px 15px 0;
    padding-bottom: 20px;
}

/* ========== 顶部按钮行 ========== */
.top-row {
    display: flex;
    justify-content: space-between;
}
.btn-group {
    display: flex;
    gap: 5px;
}
.dir-btn {
    width: 50px;
}
.time-btn {
    min-width: 50px;
}

/* ========== 金额 + 明细 ========== */
.amount-row {
    margin: 10px 0;
    display: flex;
    align-items: center;
    gap: 8px;
}
.amount-input {
    flex: 0 0 180px;
    min-width: 0;
    box-sizing: border-box;
    font-size: 18px;
    padding: 8px;
    border: 1px solid #eee;
    border-radius: 6px;
}
.detail-btn {
    flex: 1;
    height: 39px;
    font-size: 16px;
}

/* ========== 分类 ========== */
.category-wrap {
    margin-top: 10px;
}
.category-row {
    display: flex;
    flex-wrap: wrap;
    gap: 4px;
    margin-bottom: 8px;
}
.cate-item {
    flex: 1;
    min-width: 60px;
    padding: 8px 4px;
    border-radius: 6px;
    font-size: 13px;
    text-align: center;
    white-space: nowrap;
    box-sizing: border-box;
    background: #f2f3f5;
    color: #333;
}
.cate-item.active {
    background: #1989fa;
    color: #fff;
}
.cate-item.sub {
    background: #e8f4ff;
    color: #1989fa;
}
.cate-item.sub.active {
    background: #1989fa;
    color: #fff;
}

/* ========== 备注 ========== */
.remark-field {
    padding: 6px 1px;
}

/* ========== 底部按钮 ========== */
.action-row {
    display: flex;
    gap: 10px;
    margin-top: 20px;
}

/* ========== 明细弹窗 ========== */
.detail-popup {
    padding: 16px 12px;
    height: 100%;
    box-sizing: border-box;
    display: flex;
    flex-direction: column;
}
.detail-popup-title {
    font-size: 15px;
    font-weight: 600;
    text-align: center;
    margin: 6px 0 10px;
    color: #323233;
}
.detail-toolbar {
    display: flex;
    align-items: center;
    gap: 8px;
    margin-bottom: 8px;
}
.small-btn {
    height: 28px;
    font-size: 12px;
    padding: 0 10px;
    border-radius: 5px;
}
.mini-btn {
    height: 22px;
    font-size: 11px;
    padding: 0 8px;
    border-radius: 4px;
}
.detail-toolbar-total {
    margin-left: auto;
    font-weight: bold;
    color: #1989fa;
    font-size: 12px;
}
.detail-empty {
    text-align: center;
    color: #969799;
    font-size: 12px;
    padding: 20px 0;
}
.detail-list {
    flex: 1;
    overflow-y: auto;
    padding-right: 2px;
}
.detail-card {
    border: 1px solid #ebedf0;
    border-radius: 6px;
    padding: 4px 0 2px;
    margin-bottom: 6px;
    background: #fafbfc;
}
.detail-card-head {
    display: flex;
    align-items: center;
    justify-content: space-between;
    padding: 0 8px 2px;
}
.detail-card-index {
    font-size: 11px;
    color: #969799;
    font-weight: 600;
}
.detail-card-row {
    display: flex;
}
.detail-card-row .detail-field {
    flex: 1;
}
.detail-field {
    padding: 4px 8px;
}
.detail-popup-footer {
    padding-top: 8px;
}
</style>
