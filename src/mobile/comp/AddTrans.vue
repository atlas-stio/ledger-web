<!-- src/mobile/comp/AddTrans.vue -->
<template>
    <TransForm
        v-model:show="show"
        mode="add"
        :loading="loading"
        :submitting="submitting"
        :category-list="categoryList"
        :initial-data="formData"
        :texts="texts"
        @direction-change="onDirectionChange"
        @submit="onSubmit" />
</template>

<script>
import dayjs from "dayjs";
import TransForm from "./TransForm.vue";
import { msg } from "../../utils/message.ts";
import { Getcategory, AddTransactions } from "../../api/basic.js";

export default {
    name: "AddTrans",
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
            texts: {
                cancel: "取消",
                submit: "保存",
            },
        };
    },
    methods: {
        async onOpenDialog() {
            this.formData = {
                direction: 2,
                amount: "",
                cid: "",
                occ_time: dayjs().format("YYYY-MM-DDTHH:mm:ssZZ"),
                remark: "",
                detail: [],
                tags: [],
            };
            this.categoryList = [];
            this.submitFlag = 1;
            this.submitting = false;
            this.show = true;
            await this.fetchCategory(2);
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
                await AddTransactions({
                    cid: payload.cid,
                    occ_time: payload.occ_time,
                    amount,
                    remark: payload.remark,
                    detail: payload.detail,
                    // 新增不携带 tags
                });
                msg.success("添加成功");
                this.$globalBus.emit("onRefresh");
                this.$emit("success");
                this.show = false;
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
