// src/utils/echarts.js
import * as echarts from "echarts/core";

import { BarChart, PieChart, LineChart } from "echarts/charts";

import {
    GridComponent,
    TooltipComponent,
    TitleComponent,
    GraphicComponent,
} from "echarts/components";

import { LabelLayout, AxisBreak } from "echarts/features";

import { CanvasRenderer } from "echarts/renderers";

echarts.use([
    BarChart,
    PieChart,
    LineChart,
    GridComponent,
    TooltipComponent,
    TitleComponent,
    GraphicComponent,
    LabelLayout,
    AxisBreak,
    CanvasRenderer,
]);

export default echarts;
