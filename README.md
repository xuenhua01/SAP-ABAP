# SAP ABAP

个人 ABAP 接口代码。按功能分目录。RAP / Fiori 不放这里。

## 目录

- `yuanjing/`：远景项目（采购订单创建、发送、价格）。信息记录创建函数的传参和报错 `WRITE` 卡住的原因在 `yuanjing/info-record/README.md`。其余目录保持原位。
- `mes/prodord-comp`：MES 生产订单组件更新。函数 `Z_CN_PP_PRODORD_COMP_UPDATE`，按报文插入或删除生产订单组件。
- `mm/bess-inbound`：BESS 交货单入库。
  - `dn-receive`：接收交货单。函数 `ZMM_BESS_CREATE_PO`。
  - `standard-po`：标准件创建采购订单。报表 `ZCNMMR0028` 的 `D01`、`F01`。
  - `loose-parts-gr`：散件收货。Include `ZCNMMR0028_F02`。
  - `inbound-delivery`：内向交货并整行收货。报表 `ZCNMMR0029`。
