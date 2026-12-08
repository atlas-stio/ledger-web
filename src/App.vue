<!-- src/App.vue -->
<script setup>
import zhCn from "element-plus/es/locale/lang/zh-cn";
</script>

<template>
    <el-config-provider :locale="zhCn">
        <router-view v-slot="{ Component }">
            <keep-alive :include="['MobileLayout', 'Layout']">
                <component :is="Component" />
            </keep-alive>
        </router-view>
    </el-config-provider>
</template>
