# 内向交货并整行收货

命名：`NAME:ZCNMMR0029-BAPI-BATCH-BDC`。以后按这个名字找创建交货的 BAPI 和维护批次的 BDC。

| 功能 | 在程序里的位置 |
| --- | --- |
| `BAPI_DELIVERYPROCESSING_EXEC` | 创建内向交货 |
| `WS_DELIVERY_UPDATE` | 收货 |
| `BAPI_BATCH_CHANGE` | 批次主数据的供应商批次 |
| `frm_bdc_set_batch` | VL32N 维护批次 BDC，写 `LIPS-CHARG`、`LIPS-LICHN` |
| `frm_bdc_post_gr` | VL32N 过账收货 BDC。`WS_DELIVERY_UPDATE` 没出凭证时才走 |

报表 `ZCNMMR0029`。选择屏幕 `S_EBELN`。对采购订单创建内向交货，再过账收货。

创建交货用 `BAPI_DELIVERYPROCESSING_EXEC`，收货用 `WS_DELIVERY_UPDATE`。结果记到 `ZCNMMT0061`。

散件行在交货单创建之后、收货之前，用 VL32N BDC 写两个字段：

- 批次 `LIPS-CHARG`：能源 DN，补前导零到 10 位。
- 供应商批次 `LIPS-LICHN`：`ZMATNR_PKG` 外部号第 3 到第 7 位，接上这 10 位 DN。例如 `12345` + `0080001234` = `123450080001234`。

0060 上没有采购订单时，用 `ZMATNR_PKG = EKKO-SUBMI` 找到对应行。大部件不进这段 BDC，仍按原来的创建交货和收货。

## 源码

`ZCNMMR0029.abap` 是完整报表。
