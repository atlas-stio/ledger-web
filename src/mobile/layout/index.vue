<!-- src/mobile/layout/index.vue -->
<template>
    <router-view v-slot="{ Component }">
        <keep-alive :include="['HomeIndexMob']">
            <component :is="Component" />
        </keep-alive>
    </router-view>
</template>

<script>
export default {
    name: "MobileLayout",
    components: {},
    props: {},
    data() {
        return {
            active: 0,
        };
    },
    methods: {
        OnSwitchRoutes(activePath) {
            this.$router.push({ path: activePath });
        },
    },
    created() {},
};
</script>
