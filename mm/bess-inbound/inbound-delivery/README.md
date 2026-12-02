# 内向交货并整行收货

报表 `ZCNMMR0029`。选择屏幕 `S_EBELN`。对采购订单创建内向交货，再过账收货，并用 `VL32N` 的 BDC 写行项目生产日期 `LIPS-HSDAT`。

创建交货用 `BAPI_DELIVERYPROCESSING_EXEC`，收货用 `WS_DELIVERY_UPDATE`。数量来自采购订单行，不使用交货单上的数量。结果记到 `ZCNMMT0061`。

散件收货当前会 `SUBMIT` 这个报表。这个程序保持不动，收货数量的差异放在 `ZCNMMR0028_F02` 里处理。

## 源码

`ZCNMMR0029.abap` 是完整报表。
