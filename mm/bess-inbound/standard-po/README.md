# 标准件创建采购订单

报表 `ZCNMMR0028` 里处理标准交货单的部分。选择屏幕上的 `P_BUKRS`、`S_PROJ`、`S_DATE`、`P_STATUS` 在系统里的主程序中，这批源码不含那段主程序。

`ZCNMMR0028_D01` 是数据定义。ALV 上有 `STATUS`、`PSPID_S` 和散件包物料号 `ZMATNR_PKG`（数据元素 `MATNR`）。`ZCNMMR0028_F01` 取数、显示 ALV，并对勾选的标准行调用 `BAPI_PO_CREATE1`。

过账前先 `PERFORM frm_lp_handoff`，把散件行交给 `ZCNMMR0028_F02`。散件是 `PSPID_S` 没有 `/`，或 `/` 后第一位不是 `P`。`/P` 的大部件仍在 `F01` 里建采购订单。`F01` 里原来直接 `SUBMIT ZCNMMR0029` 的语句保持注释。

主程序需要同时包含：

- `ZCNMMR0028_D01`
- `ZCNMMR0028_F01`
- `ZCNMMR0028_F02`（在 `../loose-parts-gr`）
