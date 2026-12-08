// src/mixins/keepAliveScroll.js
import { nextTick } from "vue";

/**
 * keep-alive 列表页滚动位置保持
 *
 * 约定：
 *  - 组件被 keep-alive 缓存（include 组件 name）
 *  - 组件内覆盖 getScrollEl() 返回真正的滚动容器（默认 $el）
 *
 * 行为：
 *  - 首次进入：不恢复，只绑定监听
 *  - 离开（deactivated）：保存当前位置
 *  - 返回（activated）：恢复位置
 *  - 主动刷新后调用 resetScroll() 回到顶部
 */
export default {
    data() {
        return {
            /** 已保存的滚动位置（离开时记录） */
            savedScrollTop: 0,
            /** 是否已经历过首次 activated（用于区分首次进入与返回） */
            hasActivated: false,
            /** 实时滚动位置（滚动时同步，deactivated 时直接用它，避免读不到 DOM） */
            liveScrollTop: 0,
        };
    },

    mounted() {
        // 缓存滚动容器引用，避免 beforeUnmount 时 $el 已不可用
        this.$nextTick(() => {
            this.scrollEl = this.getScrollEl();
            if (!this.scrollEl) return;

            this.handleScroll = () => {
                this.liveScrollTop = this.scrollEl.scrollTop;
            };
            this.scrollEl.addEventListener("scroll", this.handleScroll, { passive: true });
            // 同步一次初始值
            this.liveScrollTop = this.scrollEl.scrollTop;
        });
    },

    beforeUnmount() {
        if (this.scrollEl && this.handleScroll) {
            this.scrollEl.removeEventListener("scroll", this.handleScroll);
        }
        this.scrollEl = null;
        this.handleScroll = null;
    },

    activated() {
        // 首次进入：不恢复，只标记
        if (!this.hasActivated) {
            this.hasActivated = true;
            // 确保 liveScrollTop 与 DOM 一致
            this.$nextTick(() => {
                if (this.scrollEl) this.liveScrollTop = this.scrollEl.scrollTop;
            });
            return;
        }
        // 返回：恢复位置
        this.restoreScroll();
    },

    deactivated() {
        // 用实时值，不读 DOM（此时 DOM 可能已被 keep-alive 隐藏）
        this.savedScrollTop = this.liveScrollTop;
        // 防止离开时 loading 未复位，返回后卡住
        if (this.loading) this.loading = false;
    },

    methods: {
        /** 可覆盖：返回真正的滚动容器，默认组件根节点 */
        getScrollEl() {
            return this.$el;
        },

        /** 恢复滚动位置（双层 nextTick 确保 DOM 稳定，兼容图片等异步渲染） */
        async restoreScroll() {
            await nextTick();
            await nextTick();
            if (!this.scrollEl) this.scrollEl = this.getScrollEl();
            if (this.scrollEl) {
                this.scrollEl.scrollTop = this.savedScrollTop;
                this.liveScrollTop = this.savedScrollTop;
            }
        },

        /** 主动重置：刷新数据后回到顶部 */
        resetScroll() {
            this.savedScrollTop = 0;
            this.liveScrollTop = 0;
            if (this.scrollEl) this.scrollEl.scrollTop = 0;
        },
    },
};
