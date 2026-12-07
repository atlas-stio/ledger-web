import { createApp } from "vue";

import EventBusPlugin from "./utils/event-bus.js";

import "element-plus/dist/index.css";
import "vant/lib/index.css";

import "./styles/normalize.css";
import "./styles/index.less";

import router from "./router";

import App from "./App.vue";

const app = createApp(App);

app.use(router);
app.use(EventBusPlugin);

app.mount("#app");
