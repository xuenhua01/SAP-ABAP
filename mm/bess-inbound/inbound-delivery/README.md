# 内向交货并整行收货

大部件和散件在 `ZCNMMR0029` 里分开。

大部件命名：`NAME:ZCNMMR0029-GN-DELIVERY-WABU`。整张采购订单一张内向交货。

| 功能 | 位置 |
| --- | --- |
| `GN_DELIVERY_CREATE` | 创建内向交货，序列号走 `IT_GN_SERNR` |
| `frm_bdc_update_hsdat` | VL32N 写生产日期 `LIPS-HSDAT` |
| `frm_bdc_post_gr` | VL32N `=WABU_T` 收货 |

散件命名：`NAME:ZCNMMR0029-BATCH-BDC`。有散件行的采购订单整单进 `frm_lp_process_po`，不进上面的大部件循环。

| 功能 | 位置 |
| --- | --- |
| `GN_DELIVERY_CREATE` | 每个采购订单行单独建内向交货 |
| `frm_bdc_set_batch` | 建单后写 `LIPS-CHARG`、`LIPS-LICHN` |
| `frm_bdc_update_hsdat`、`frm_bdc_post_gr` | 再写生产日期并收货 |

报表 `ZCNMMR0029`。选择屏幕 `S_EBELN`。结果记到 `ZCNMMT0061`。

散件行在交货单创建之后、收货之前，用 VL32N BDC 写两个字段：

- 批次 `LIPS-CHARG`：能源 DN，补前导零到 10 位。
- 供应商批次 `LIPS-LICHN`：`ZMATNR_PKG` 外部号第 3 到第 7 位，接上这 10 位 DN。例如 `12345` + `0080001234` = `123450080001234`。

0060 上没有采购订单时，用 `ZMATNR_PKG = EKKO-SUBMI` 找到对应行。大部件不进这段 BDC，仍按原来的创建交货和收货。

## 源码

`ZCNMMR0029.abap` 是完整报表。
