# 散件收货

`ZCNMMR0028_F02` 从 `F01` 的过账里接走散件行。`PSPID_S` 有值且不含 `/` 才是散件，值是包物料。用原始 `PSPID_S` 查 `EKKO-SUBMI`，一个包对应一张有效采购订单。

交货单和采购订单按物料加单位的合计数量比较，不按行一一对应。交货单数量不能大于未清采购订单数量。整张采购订单只有在全部 `ELIKZ = X` 或全部删除时才挡住。

## 现在用的

`ZCNMMR0028_F02.abap`。校验通过后 `SUBMIT zcnmmr0029`，数量是采购订单行 `EKPO-MENGE`。失败且已经有内向交货单时，只重做 `WS_DELIVERY_UPDATE`。

## 先不激活

`ZCNMMR0028_F02_DN_QTY.abap`。Include 名同样是 `ZCNMMR0028_F02`，按交货单 `LFIMG` 分到包采购订单的未清行，自己调用 `BAPI_DELIVERYPROCESSING_EXEC` 和 `WS_DELIVERY_UPDATE`，不调用 `ZCNMMR0029`。

顾问选定这套之前，不要用它覆盖系统里的 `ZCNMMR0028_F02`。两套都不要改 `ZCNMMR0029`。
