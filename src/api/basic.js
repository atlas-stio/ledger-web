// src/api/basic.js
/*
 * 与后台交互模块 （依赖已封装的ajax函数）
 * 包含n个接口请求函数的模块，函数的返回值是promise对象
 */
import ajax from "./ajax";
/**
 * ajax 有如下4个参数
 * @param {*} url 请求路径，默认为空
 * @param {*} method 请求方法，默认为GET
 * @param {*} params 请求参数，默认为空对象
 * @param {*} data 请求参数，默认为空对象
 */

/** *********************************用户相关**************************************************** */
export const logout = () => ajax("/api/uias/v1/user/logout", "POST");
export const basicInfo = () => ajax("/api/uias/v1/uias/user/basicInfo", "GET", null, null);

// 需要添加前缀: /api/ledger
// PATCH /v1/transactions/:id   修改记账
export const GetTransactions = (params) => ajax("/api/ledger/v1/transactions", "GET", params, null);
export const AddTransactions = (data) => ajax("/api/ledger/v1/transactions", "POST", null, data);
export const EditTransactions = (id, data) => ajax(`/api/ledger/v1/transactions/${id}`, "PATCH", null, data);
export const DelTransactions = (id) => ajax(`/api/ledger/v1/transactions/${id}`, "DELETE", null, null);
export const GetTranDetails = (id) => ajax(`/api/ledger/v1/transactions/${id}`, "GET", null, null);
export const GetStatistic = (params) => ajax("/api/ledger/v1/bill/statistic", "GET", params, null);
export const GetBillDetails = (id) => ajax(`/api/ledger/v1/bill/${id}`, "GET", null, null);
export const getDetailList = (params) => ajax(`/api/ledger/v1/details`, "GET", params, null);

// 数据总览
export const GetCycleSummary = (params) => ajax(`/api/ledger/v1/stat/cycle-summary`, "GET", params, null);
export const GetChartDay = (params) => ajax(`/api/ledger/v1/stat/chart/day`, "GET", params, null);
export const GetChartCategory = (params) => ajax(`/api/ledger/v1/stat/category`, "GET", params, null);
export const GetChartExpenseRank = (params) => ajax(`/api/ledger/v1/stat/expense-rank`, "GET", params, null);
export const GetChartMonth = (params) => ajax(`/api/ledger/v1/stat/chart/month`, "GET", params, null);
export const GetChartYear = (params) => ajax(`/api/ledger/v1/stat/chart/year`, "GET", params, null);

// 分类管理
//    GET /v1/category                    查询记账单
// DELETE /v1/category/:category_id       删除分类
//   POST /v1/category/:category_id/sub   添加子分类 body:{"name":"加油"}
//   POST /v1/category/main               添加主分类 body:{"name":"小车","direction":2}  direction => 1:收入,2:支出
//  PATCH /v1/category/:id                修改分类名称body:{"name":"新名称"}
//    PUT /v1/category/sort/main            父类排序 body:{"direction":2,"category":{"ids":[2,4,6]}}
//    PUT /v1/category/:categoryId/sort/sub 子类排序 body:{"category":{"ids":[12,11,13]}}

export const Getcategory = (params) => ajax("/api/ledger/v1/category", "GET", params, null);
export const DelCategory = (id) => ajax(`/api/ledger/v1/category/${id}`, "DELETE", null, null);
export const AddSubCategory = (paths, data) => ajax(`/api/ledger/v1/category/${paths.id}/sub`, "POST", null, data);
export const AddMainCategory = (data) => ajax(`/api/ledger/v1/category/main`, "POST", null, data);
export const EditCategory = (id, data) => ajax(`/api/ledger/v1/category/${id}`, "PATCH", null, data);
// 分类排序
export const SortMainCategory = (data) => ajax("/api/ledger/v1/category/sort/main", "PUT", null, data);
export const SortSubCategory = (id, data) => ajax(`/api/ledger/v1/category/${id}/sort/sub`, "PUT", null, data);

// 标签
//   GET /v1/tags/hot         高频推荐标签 ?limit=10
//   GET /v1/tags/search      模糊搜索历史标签 ?keyword=xx&limit=10
//   GET /v1/bill/:id/tags    查询某条账单全部标签
export const GetHotTags = (params) => ajax("/api/ledger/v1/tags/hot", "GET", params, null);
export const SearchTags = (params) => ajax("/api/ledger/v1/tags/search", "GET", params, null);
export const GetBillTags = (id) => ajax(`/api/ledger/v1/bill/${id}/tags`, "GET", null, null);
