# 散件收货

`ZCNMMR0028_F02` 从 `F01` 的过账里接走散件行。散件是 `PSPID_S` 有值，并且没有 `/`，或者 `/` 后第一位不是 `P`。`K-0801/P001` 这种是大部件，留在 `F01`。

正式处理前按 `PSPID_S` 取散件包物料号，写入 `ZCNMMT0060-ZMATNR_PKG` 并回写表。取不到的行状态写 `E`，消息是「未找到对应的散件包物料号」，本轮不再往下走。

取值五步：

1. `PSPID_S` 按 `/` 拆成项目号和参考点，例如 `K-0801/L001`。
2. 工厂用 `ZMMT0031-BUKRS_LY`。项目外码先按 `PROJ-PSPID` 精确转内部号，再按工厂和 `PRPS-PSPHI` 取 WBS。
3. `AFVC-PROJN` 等于该 WBS，且 `AFVC-RFPNT` 等于参考点，取出 `AUFPL`。
4. `RESB` 按 `AUFPL` 和工厂取 `STLNR`。
5. `MAST` 按 `STLNR`、工厂、`STLAN = 1` 取包物料号。

包号对上 `EKKO-SUBMI` 找采购订单。`SUBMI` 是 10 位，比较前先把包号转成外部号。

校验通过后 `SUBMIT zcnmmr0029`。失败且已经有内向交货单时，只重做收货。

## 现在用的

`ZCNMMR0028_F02.abap`。

## 先不激活

`ZCNMMR0028_F02_DN_QTY.abap`。Include 名同样是 `ZCNMMR0028_F02`，按交货单数量收货，不调用 `ZCNMMR0029`。不要用它覆盖系统里的 `ZCNMMR0028_F02`。
