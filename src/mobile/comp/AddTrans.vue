<!-- src/mobile/comp/AddTrans.vue -->
<template>
    <TransForm
        v-model:show="show"
        mode="add"
        :loading="loading"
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
                msg.error(e.data?.metadata?.message || "提交失败");
            }
        },
    },
};
</script>
