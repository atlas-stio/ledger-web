<!-- src/mobile/comp/EditTrans.vue -->
<template>
    <TransForm
        v-model:show="show"
        mode="edit"
        :loading="loading"
        :submitting="submitting"
        :category-list="categoryList"
        :initial-data="formData"
        :texts="texts"
        @direction-change="onDirectionChange"
        @submit="onSubmit" />
</template>

<script>
import TransForm from "./TransForm.vue";
import { msg } from "../../utils/message.ts";
import { Getcategory, GetBillDetails, EditTransactions } from "../../api/basic.js";

export default {
    name: "EditTrans",
    components: { TransForm },
    emits: ["success"],
    data() {
        return {
            show: false,
            loading: false,
            submitting: false, // 提交中，用于按钮 loading
            submitFlag: 1, // 1=可提交, 0=提交中
            categoryList: [],
            formData: null,
            editId: null,
            texts: {
                cancel: "取消",
                update: "更新",
                submit: "更新",
            },
        };
    },
    methods: {
        async onOpenDialog(id) {
            this.editId = id;
            this.formData = null;
            this.categoryList = [];
            this.loading = true;
            // 重置提交状态，防止上次成功后遗留 submitFlag=0 导致点击无反应
            this.submitFlag = 1;
            this.submitting = false;
            try {
                const res = await GetBillDetails(id);
                const data = res.payload || {};
                const amountNum = Number(data.amount) || 0;
                const direction = amountNum < 0 ? 2 : 1;

                this.formData = {
                    direction,
                    amount: Math.abs(amountNum) === 0 ? "" : String(Math.abs(amountNum)),
                    cid: data.cid ?? "",
                    occ_time: data.occ_time,
                    remark: data.remark ?? "",
                    detail: Array.isArray(data.detail) ? data.detail : [],
                    tags: Array.isArray(data.tags) ? [...data.tags] : [],
                };

                await this.fetchCategory(direction);
                this.show = true;
            } catch (e) {
                msg.error(e.data?.metadata?.message || "账单详情加载失败");
            } finally {
                this.loading = false;
            }
        },
        async fetchCategory(direction) {
            this.loading = true;
            try {
                const res = await Getcategory({ direction });
                this.categoryList = res.payload?.items || [];
            } finally {
                this.loading = false;
            }
        },
        onDirectionChange(direction) {
            this.fetchCategory(direction);
        },
        async onSubmit(payload) {
            if (this.submitFlag === 0) return;
            this.submitFlag = 0;
            this.submitting = true;

            let amount = Number(payload.amount);
            if (payload.direction === 2) amount = -Math.abs(amount);

            try {
                await EditTransactions(this.editId, {
                    cid: payload.cid,
                    occ_time: payload.occ_time,
                    amount,
                    remark: payload.remark,
                    detail: payload.detail,
                    tags: payload.tags, // 原样带回，不增删
                });
                msg.success("更新成功");
                this.show = false;
                this.$emit("success");
            } catch (e) {
                this.submitFlag = 1;
                msg.error(e.data?.metadata?.message || "提交失败");
            } finally {
                this.submitting = false;
            }
        },
    },
};
</script>
