<!-- src/mobile/home/index.vue -->
<template>
    <div class="home-container">
        <router-view v-slot="{ Component }">
            <keep-alive :include="['AccountListMob']">
                <component :is="Component" class="page-content" />
            </keep-alive>
        </router-view>

        <van-tabbar route v-model="active">
            <van-tabbar-item to="/transactions" icon="balance-list" @dblclick="onBillDoubleClick"> 账单 </van-tabbar-item>
            <van-tabbar-item to="/overview" icon="info">报表</van-tabbar-item>
            <van-tabbar-item icon="records" @click.prevent="onAddTransactions">添加</van-tabbar-item>
            <van-tabbar-item to="/setting" icon="setting">设置</van-tabbar-item>
        </van-tabbar>
    </div>
    <AddTrans ref="AddTrans" />
</template>

<script>
import AddTrans from "../comp/AddTrans.vue";
export default {
    name: "HomeIndexMob",
    components: { AddTrans },
    data() {
        return {
            active: "",
        };
    },
    watch: {
        $route: {
            immediate: true,
            handler() {
                this.active = this.$route.path;
            },
        },
    },
    methods: {
        // 打开添加弹窗
        onAddTransactions() {
            this.$refs.AddTrans.onOpenDialog();
        },

        // ====================== 双击账单刷新 ======================
        onBillDoubleClick() {
            // 只在账单页才刷新
            if (this.active === "/bill") {
                this.$globalBus.emit("onRefresh");
            }
        },
    },
};
</script>

<style scoped>
.home-container {
    height: 100vh;
    display: flex;
    flex-direction: column;
    background-color: var(--color-background);
}

.page-content {
    flex: 1;
    overflow-y: auto;
    padding-bottom: var(--van-tabbar-height, 50px);
    box-sizing: border-box;
}
</style>
