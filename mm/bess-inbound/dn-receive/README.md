# 接收交货单

函数 `ZMM_BESS_CREATE_PO`。入参 `IV_REQUEST`，出参 `EV_RESPONSE`，JSON 用 `/ui2/cl_json` 的 camel case。

请求结构是 `ZCNMMS0106`。按抬头和行项目写入 `ZCNMMT0060`，序列号写入 `ZCNMMT0060_I`。这个函数不创建采购订单。

`PSPID` 按 `/` 拆开后，沿用原来的项目和 WBS 查找。另外把传入的原始 `PSPID` 存到 `ZCNMMT0060-PSPID_S`：含 `/` 是标准件，不含 `/` 是散件。

散件行如果库里状态已经是 `2` 或 `S`，这次不覆盖，消息追加「已处理,本次跳过」。状态是 `E` 且已有采购订单号时，保留原来的状态和 `EBELN`。标准行不写 `STATUS`。

## 源码

- `ZMM_BESS_CREATE_PO.abap`：当前版本，带散件处理。
- `ZMM_BESS_CREATE_PO_ORIGINAL.abap`：2026-11-24 从生产机还原的改前版本。不写 `PSPID_S`、`STATUS`。只作对照，不要激活成当前函数。

以后改散件时，在当前版本上改标了 `>>> [NEW]` 的块。原来的 JSON、项目拆分、写表和提交不要顺手改。
