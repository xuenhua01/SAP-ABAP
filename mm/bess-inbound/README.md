# BESS 交货单入库

外部系统传入交货单，标准件创建采购订单，散件按包采购订单收货。四个功能分开存放，每个目录里是该功能的完整源码。

| 顺序 | 功能 | 目录 | 程序 |
| --- | --- | --- | --- |
| 1 | 接收交货单 | `dn-receive` | 函数 `ZMM_BESS_CREATE_PO` |
| 2 | 标准件创建采购订单 | `standard-po` | 报表 `ZCNMMR0028` 的 `D01`、`F01` |
| 3 | 散件收货 | `loose-parts-gr` | Include `ZCNMMR0028_F02` |
| 4 | 内向交货并整行收货 | `inbound-delivery` | 报表 `ZCNMMR0029` |

`PSPID` 含 `/` 的是标准件，走功能 2。不含 `/` 的是散件包物料，走功能 3。散件用原始 `PSPID_S` 对 `EKKO-SUBMI` 找包采购订单。

当前散件收货调用 `ZCNMMR0029`，数量用采购订单行 `EKPO-MENGE`。按交货单数量收货的另一套 `F02` 只保存在 `loose-parts-gr`，顾问选定前不要激活。`ZCNMMR0029` 不改。
