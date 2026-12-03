# BESS 交货单入库

外部系统传入交货单，标准件创建采购订单，散件按包采购订单收货。四个功能分开存放，每个目录里是该功能的完整源码。

| 顺序 | 功能 | 目录 | 程序 |
| --- | --- | --- | --- |
| 1 | 接收交货单 | `dn-receive` | 函数 `ZMM_BESS_CREATE_PO` |
| 2 | 标准件创建采购订单 | `standard-po` | 报表 `ZCNMMR0028` 的 `D01`、`F01` |
| 3 | 散件收货 | `loose-parts-gr` | Include `ZCNMMR0028_F02` |
| 4 | 内向交货 BAPI、收货、维护批次 BDC | `inbound-delivery` | 报表 `ZCNMMR0029`，命名 `NAME:ZCNMMR0029-BAPI-BATCH-BDC` |

`PSPID_S` 里 `/` 后第一位是 `P` 的是大部件，走功能 2。没有 `/`，或 `/` 后第一位不是 `P`（例如 `K-0801/L001`）的是散件，走功能 3。

散件包号在 `F02` 处理前写入 `ZCNMMT0060-ZMATNR_PKG`，再按这个包号对 `EKKO-SUBMI` 找采购订单。散件收货调用 `ZCNMMR0029`。大部件在 `ZCNMMR0029` 里走 `GN_DELIVERY_CREATE` 和 VL32N `WABU_T`。散件整单进 `frm_lp_process_po`，建单后用 BDC 写批次，再走同一套生产日期和收货。

按交货单数量收货的另一套 `F02` 只保存在 `loose-parts-gr/ZCNMMR0028_F02_DN_QTY.abap`，不要激活。
